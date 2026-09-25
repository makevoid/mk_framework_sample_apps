# frozen_string_literal: true

require 'json'
require 'digest'
require 'securerandom'
require 'rack/utils'

module SampleApp9
  # Protects backoffice access with throttled login and expiring sessions.
  module AdminAuth
    COOKIE = 'volte_admin_session'
    LIFETIME = 8 * 60 * 60
    DEMO_PASSWORD = 'admin482619'
    @attempts = {}
    @lock = Mutex.new

    def self.digest(value) = Digest::SHA256.hexdigest(value)
    def self.token(request) = request.cookies.fetch(COOKIE, '')

    def self.require_session!(request)
      session = DB[:admin_sessions][token_digest: digest(token(request))]
      return if session && session[:expires_at] > Time.now.utc

      request.halt [401, { 'content-type' => 'application/json', 'cache-control' => 'no-store' }, [JSON.generate(error: 'Please sign in to the backoffice.')]]
    end

    def self.require_json!(request)
      raise MK::BadRequest, 'Expected application/json' unless request.media_type == 'application/json'
    end

    def self.login(request, password)
      require_json!(request)
      now = Time.now.utc
      throttle!(request, now)
      verify_password!(request, password)
      establish(request, now)
    end

    def self.throttle!(request, now)
      allowed = @lock.synchronize do
        @attempts.delete_if { |_key, entry| entry[:until] <= now }
        entry = (@attempts[request.ip] ||= { count: 0, until: now + 60 })
        entry[:count] += 1
        entry[:count] <= 10
      end
      return if allowed

      request.halt [429, { 'content-type' => 'application/json', 'cache-control' => 'no-store', 'retry-after' => '60' },
                    [JSON.generate(error: 'Too many sign-in attempts. Try again in a minute.')]]
    end

    def self.verify_password!(request, password)
      expected = ENV.fetch('VOLTE_ADMIN_PASSWORD', DEMO_PASSWORD)
      return if !expected.empty? && Rack::Utils.secure_compare(digest(password), digest(expected))

      request.halt [401, { 'content-type' => 'application/json', 'cache-control' => 'no-store' }, [JSON.generate(error: 'Incorrect password. Please try again.')]]
    end

    def self.establish(request, now)
      @lock.synchronize { @attempts.delete(request.ip) }
      value = SecureRandom.hex(32)
      DB.transaction do
        DB[:admin_sessions].where { expires_at <= now }.delete
        DB[:admin_sessions].where(token_digest: digest(token(request))).delete
        DB[:admin_sessions].insert(token_digest: digest(value), expires_at: now + LIFETIME)
      end
      request.response.set_cookie(COOKIE, value: value, path: '/', httponly: true, same_site: :strict, secure: request.ssl?, max_age: LIFETIME)
      { authenticated: true }
    end

    def self.logout(request)
      require_json!(request)
      DB[:admin_sessions].where(token_digest: digest(token(request))).delete
      request.response.delete_cookie(COOKIE, path: '/', httponly: true, same_site: :strict, secure: request.ssl?)
      { authenticated: false }
    end
  end
end

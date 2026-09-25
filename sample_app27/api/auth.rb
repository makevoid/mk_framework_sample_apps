# frozen_string_literal: true

require 'openssl'
require 'securerandom'
require 'digest'
require 'rack/utils'
module SampleApp27
  # Authenticates local accounts and manages their sessions.
  module Auth
    COOKIE = 'commonground_session'
    @attempts = {}
    @mutex = Mutex.new
    def self.hash_password(password, salt = SecureRandom.hex(16))
      derived = OpenSSL::KDF.pbkdf2_hmac(password, salt: salt, iterations: 600_000, length: 32, hash: 'SHA256').unpack1('H*')
      "#{salt}:#{derived}"
    end

    def self.password_valid?(password, encoded)
      Rack::Utils.secure_compare(hash_password(password, encoded.split(':').first), encoded)
    end

    def self.digest(value) = Digest::SHA256.hexdigest(value)

    def self.user(request)
      return request.env['commonground.user'] if request.env.key?('commonground.user')

      session = DB[:auth_sessions].where(token_digest: digest(request.cookies.fetch(COOKIE, ''))).where { expires_at > Time.now.utc }.first
      request.env['commonground.user'] = session && DB[:participant_accounts][id: session[:account_id]]
    end

    def self.require_user!(request, *roles)
      value = user(request) or raise MK::Unauthorized, 'Please sign in to continue'
      raise MK::Forbidden, 'This action is not available for your account' if !roles.empty? && !roles.include?(value[:role])

      value
    end

    def self.public_user(user)
      user.slice(:id, :name, :email, :role)
    end

    def self.throttle!(request)
      now = Time.now
      allowed = @mutex.synchronize do
        @attempts.delete_if { |_key, value| value[:until] <= now }
        entry = (@attempts[request.ip] ||= { count: 0, until: now + 60 })
        entry[:count] += 1
        entry[:count] <= 10
      end
      return if allowed

      request.halt [429, { 'content-type' => 'application/json', 'cache-control' => 'no-store', 'retry-after' => '60' },
                    [JSON.generate(error: 'Too many attempts. Try again in a minute.')]]
    end

    def self.establish(request, user)
      now = Time.now.utc
      token = SecureRandom.hex(32)
      DB.transaction do
        DB[:auth_sessions].where { expires_at <= now }.delete
        DB[:auth_sessions].where(token_digest: digest(request.cookies.fetch(COOKIE, ''))).delete
        DB[:auth_sessions].insert(token_digest: digest(token), account_id: user[:id], expires_at: now + 28_800, created_at: now)
      end
      request.response.set_cookie(COOKIE, value: token, path: '/', httponly: true, same_site: :strict, secure: request.ssl?, max_age: 28_800)
      @mutex.synchronize { @attempts.delete(request.ip) }
      { user: public_user(user) }
    end

    def self.login(request)
      throttle!(request)
      input = request.input.permit(email: String, password: String)
      password = input.fetch(:password, '')
      raise MK::BadRequest, 'Password is too long' if password.length > 128

      user = DB[:participant_accounts][email: input.fetch(:email, '').strip.downcase]
      encoded = user ? user[:password_hash] : "#{'0' * 32}:#{'0' * 64}"
      valid = password_valid?(password, encoded)
      raise MK::Unauthorized, 'Incorrect email or password' unless user && valid

      establish(request, user)
    end

    def self.registration_details(input)
      name = input.fetch(:name, '').strip
      email = input.fetch(:email, '').strip.downcase
      password = input.fetch(:password, '')
      unless (1..100).cover?(name.length) && email.length <= 254 && /\A[^\s@]+@[^\s@]+\.[^\s@]+\z/.match?(email) && (10..128).cover?(password.length)
        raise MK::ValidationError, 'Enter a name, valid email, and a password of 10–128 characters'
      end

      [name, email, password]
    end

    def self.register(request)
      throttle!(request)
      input = request.input.permit(name: String, email: String, password: String, role: String)
      name, email, password = registration_details(input)
      raise MK::BadRequest, 'Registration creates a member account' unless input.fetch(:role, 'member') == 'member'

      DB.transaction do
        id = DB[:participant_accounts].insert(name: name, email: email, password_hash: hash_password(password), role: 'member', created_at: Time.now.utc)
        establish(request, DB[:participant_accounts][id: id])
      end
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'This email already has an account'
    end

    def self.logout(request)
      DB[:auth_sessions].where(token_digest: digest(request.cookies.fetch(COOKIE, ''))).delete
      request.response.delete_cookie(COOKIE, path: '/', httponly: true, same_site: :strict)
      { user: nil }
    end
  end
end

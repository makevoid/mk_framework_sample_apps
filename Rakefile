# frozen_string_literal: true

require 'rake'
require 'bundler'
require 'rbconfig'
require 'socket'
require 'timeout'
require 'fileutils'

ROOT = __dir__

def app_name(number)
  format('sample_app%02d', number)
end

def app_directories
  Dir.glob(File.join(ROOT, 'sample_app*', 'api')).select { |dir| File.file?(File.join(dir, 'config.ru')) }
     .sort_by { |dir| File.basename(File.dirname(dir)).delete_prefix('sample_app').to_i }
end

def app_numbers
  app_directories.map { |dir| File.basename(File.dirname(dir)).delete_prefix('sample_app').to_i }
end

def app_number(value)
  numbers = app_numbers
  abort "Choose an app number (#{numbers.join(', ')}): bundle exec rake 'start_app[1]'" unless
    /\A(?:0?[1-9]|[1-9][0-9]+)\z/.match?(value.to_s) && numbers.include?(value.to_i)
  value.to_i
end

def bundle_env(directory)
  env = { 'BUNDLE_GEMFILE' => File.join(directory, 'Gemfile'),
          'BUNDLE_LOCKFILE' => File.join(directory, 'Gemfile.lock') }
  env['BUNDLE_PATH'] = File.expand_path(Bundler.settings[:path], Bundler.root) if Bundler.settings[:path]
  env
end

def run_apps(command, directories = app_directories)
  failed = []
  directories.each do |directory|
    name = File.basename(File.dirname(directory))
    puts "Running #{name}"
    ok = Bundler.with_unbundled_env { system(bundle_env(directory), *command, chdir: directory) }
    failed << name unless ok
  end
  raise "Sample commands failed: #{failed.join(', ')}" unless failed.empty?
end

def stop_children(children)
  children.each do |pid|
    Process.kill('TERM', -pid)
  rescue Errno::ESRCH
    nil
  end
  children.each do |pid|
    Timeout.timeout(5) { Process.waitpid(pid) }
  rescue Errno::ECHILD
    nil
  rescue Timeout::Error
    Process.kill('KILL', -pid)
    Process.waitpid(pid)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  end
end

def launch_samples(numbers, single:)
  ui_port = Integer(ENV.fetch('UI_PORT', single ? (5180 + numbers.first).to_s : '5180'))
  raise 'API_PORT applies only to start_app[number]' if !single && ENV['API_PORT']
  base = Integer(ENV.fetch('API_BASE_PORT', '9400'))
  api_ports = numbers.to_h { |n| [n, Integer(single ? ENV.fetch('API_PORT', (base + n).to_s) : base + n)] }
  ports = api_ports.values + [ui_port]
  raise 'Ports must be distinct integers between 1 and 65535' unless ports.uniq == ports && ports.all? { |port| (1..65_535).cover?(port) }

  numbers.each do |n|
    raise "Missing frontend: #{app_name(n)}/ui" unless File.file?(File.join(ROOT, app_name(n), 'ui', 'index.html'))
  end
  package = File.join(ROOT, 'node_modules', 'mkframe')
  raise 'Run npm ci in the repository root to install published mkframe and Vite' unless
    File.file?(File.join(package, 'package.json')) && !File.symlink?(package) &&
    File.file?(File.join(ROOT, 'node_modules', 'vite', 'bin', 'vite.js'))

  ports.each do |port|
    TCPServer.open('127.0.0.1', port, &:close)
  rescue Errno::EADDRINUSE
    abort "Port #{port} is already occupied. Choose another port or API_BASE_PORT."
  end

  logs = File.join(ROOT, 'artifacts', 'development')
  FileUtils.mkdir_p(logs)
  children = []
  interrupted = false
  %w[INT TERM].each { |signal| Signal.trap(signal) { interrupted = true } }
  begin
    Bundler.with_unbundled_env do
      numbers.each do |n|
        directory = File.join(ROOT, app_name(n), 'api')
        environment = bundle_env(directory).merge('RACK_ENV' => 'development')
        File.open(File.join(logs, "sample#{n}.log"), 'a') do |log|
          children << Process.spawn(environment, RbConfig.ruby, '-S', 'bundle', 'exec', 'puma',
                                    '--bind', "tcp://127.0.0.1:#{api_ports.fetch(n)}",
                                    File.join(directory, 'config.ru'), chdir: directory,
                                    out: log, err: log, pgroup: true)
        end
      end
      environment = api_ports.to_h { |n, port| ["MKFRAME_BACKEND#{n}_TARGET", "http://127.0.0.1:#{port}"] }
      environment['MKFRAME_SAMPLE_APP'] = single ? numbers.first.to_s : nil
      log_name = single ? "sample#{numbers.first}-ui.log" : 'ui.log'
      File.open(File.join(logs, log_name), 'a') do |log|
        children << Process.spawn(environment, 'npm', 'run', 'dev', '--', '--host', '127.0.0.1',
                                  '--port', ui_port.to_s, '--strictPort', chdir: ROOT,
                                  out: log, err: log, pgroup: true)
      end
    end

    Timeout.timeout(30) do
      ports.each do |port|
        loop do
          break if interrupted
          dead = children.find { |pid| Process.waitpid(pid, Process::WNOHANG) }
          raise "A development service exited (PID #{dead}); inspect #{logs}" if dead
          begin
            TCPSocket.new('127.0.0.1', port).close
            break
          rescue Errno::ECONNREFUSED
            sleep 0.1
          end
        end
      end
    end
    return if interrupted

    if single
      puts "Sample #{numbers.first} ready: http://127.0.0.1:#{ui_port}/"
      puts "API: http://127.0.0.1:#{api_ports.fetch(numbers.first)}"
    else
      puts "Collection ready: http://127.0.0.1:#{ui_port}/samples.html"
    end
    puts "Logs: #{logs}. Ctrl-C stops only these owned processes."
    $stdout.flush
    until interrupted
      dead = children.find { |pid| Process.waitpid(pid, Process::WNOHANG) }
      raise "A development service exited (PID #{dead}); inspect #{logs}" if dead
      sleep 0.25
    end
  ensure
    stop_children(children)
  end
end

desc 'Install the root Ruby bundle'
task(:bundle) { sh RbConfig.ruby, '-S', 'bundle', 'install' }

desc 'Install all dependencies, migrate all APIs and seed demo data'
task setup: [:bundle, :install, 'ui:install'] do
  run_apps([RbConfig.ruby, '-S', 'bundle', 'exec', 'rake', 'db:seed'])
end

desc 'Install each API bundle'
task(:install) { run_apps([RbConfig.ruby, '-S', 'bundle', 'install']) }

desc 'Run all API request suites'
task(:test) { run_apps([RbConfig.ruby, '-S', 'bundle', 'exec', 'rspec']) }
task default: :test

desc 'Explicitly seed all paired APIs'
task(:seed) { run_apps([RbConfig.ruby, '-S', 'bundle', 'exec', 'rake', 'db:seed']) }

desc 'Run every API with the UI gallery'
task(:dev) { launch_samples(app_numbers, single: false) }

desc 'Start one API and UI pair: rake "start_app[1]"'
task :start_app, [:number] do |_task, args|
  launch_samples([app_number(args[:number])], single: true)
end

namespace :ui do
  desc 'Install npm dependencies from the lockfile'
  task(:install) { sh 'npm', 'ci' }

  desc 'Build all paired frontends'
  task(:build) { sh 'npm', 'run', 'build' }
end

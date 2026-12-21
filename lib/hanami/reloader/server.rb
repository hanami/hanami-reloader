# frozen_string_literal: true

require "hanami/cli/server"

# Require all of rack: on Rack 2, `Rack::Builder.parse_file` uses `Rack::Server`, which is only
# set up by requiring `rack`.
require "rack"

module Hanami
  module Reloader
    # Runs the rack server against an app wrapped in {Middleware}.
    #
    # Hanami's own middleware stack lives inside `Hanami.app`, which a reload replaces wholesale.
    # The reloader therefore has to sit outside the app, and the only place outside it - short of
    # every app editing its `config.ru` - is between the rack config file being read and the server
    # being started.
    #
    # `Hanami::CLI::Server` hands the rack server a path to `config.ru` and lets it load the file,
    # leaving no seam there. Subclassing it opens one while still inheriting its option mapping and
    # its choice of rack server, so nothing about how a Hanami app is served is duplicated here.
    #
    # @api private
    class Server < Hanami::CLI::Server
      def initialize(stdout: $stdout, stderr: $stderr, **opts)
        super(**opts)
        @stdout = stdout
        @stderr = stderr
      end

      def call(**options)
        rack_options = Hash[
          extract_rack_fallback_options(options) + extract_overriding_options(options)
        ]

        # Read here rather than by the caller, so a `--config` option is honoured.
        rack_options[:app] = wrap(load_app(rack_options.fetch(:config)))

        rack_server.start(rack_options)
      end

      private

      # Reads the rack config file and returns its app.
      #
      # Rack 3 returns only the app. Rack 2 returns `[app, options]`, where the options come from a
      # deprecated Rack 2 feature (setting server options in a comment on the file's first line).
      # Rack 3 removed that feature, and the reloader ignores those options.
      #
      # @return [#call]
      def load_app(path)
        parsed = Rack::Builder.parse_file(path)

        # A rack app is never an array, so an array can only be Rack 2's `[app, options]`.
        parsed.is_a?(Array) ? parsed.first : parsed
      end

      # The app is only available once the rack config file has been read, so this is the first
      # point at which its config can be consulted.
      def wrap(app)
        reloading = Hanami.app.config.reloading

        unless reloading.enabled?
          @stderr.puts(
            "WARNING: `config.reloading.enabled` is false, so the app cannot be reloaded. " \
            "Starting without code reloading."
          )
          return app
        end

        file_checker = FileChecker.new(root: Hanami.app.root, dirs: reloading.watch_dirs)

        Middleware.new(app, file_checker:, stdout: @stdout)
      end
    end
  end
end

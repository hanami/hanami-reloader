# frozen_string_literal: true

require "tmpdir"
require "fileutils"

RSpec.describe Hanami::Reloader::Server do
  subject(:server) { described_class.new(rack_server:, stdout:, stderr:) }

  let(:rack_server) do
    Class.new do
      attr_reader :options

      def start(options) = @options = options
    end.new
  end

  let(:stdout) { StringIO.new }
  let(:stderr) { StringIO.new }
  let(:dir) { Pathname(Dir.mktmpdir) }

  let(:code_reloading) { true }
  let(:watch_dirs) { %w[app config lib slices] }

  before do
    dir.join("config.ru").write(<<~RUBY)
      run ->(_env) { [200, {}, ["from config.ru"]] }
    RUBY

    allow(Hanami).to receive(:app).and_return(
      double(
        "app",
        root: dir,
        config: double(
          "config",
          code_reloading: code_reloading,
          reloader: double("reloader config", watch_dirs: watch_dirs)
        )
      )
    )
  end

  after { FileUtils.remove_entry(dir) }

  def call(**options)
    Dir.chdir(dir) { server.call(config: "config.ru", **options) }
  end

  it "inherits the option mapping from Hanami::CLI::Server" do
    call(host: "127.0.0.3", port: 2000, debug: true, warn: false)

    expect(rack_server.options[:Host]).to eq("127.0.0.3")
    expect(rack_server.options[:Port]).to be(2000)
    expect(rack_server.options[:debug]).to be(true)
  end

  it "serves the app from config.ru, wrapped in the reloader middleware" do
    call

    app = rack_server.options[:app]

    expect(app).to be_a(Hanami::Reloader::Middleware)

    status, _headers, body = app.call({})
    expect(status).to eq(200)
    expect(read(body)).to eq("from config.ru")
  end

  context "when the app sets config.reloader.watch_dirs" do
    let(:watch_dirs) { %w[app config lib slices auth_app] }

    it "reloads when a file in one of those directories changes" do
      allow(Hanami).to receive(:app).and_return(
        double("app", root: dir, reload: nil, config: Hanami.app.config)
      )
      dir.join("auth_app").mkpath

      call
      dir.join("auth_app/rodauth_app.rb").write("")
      rack_server.options[:app].call({})

      expect(Hanami.app).to have_received(:reload)
      expect(stdout.string).to include("Reloaded in")
    end
  end

  it "reads the config file given by the config option" do
    dir.join("custom.ru").write(<<~RUBY)
      run ->(_env) { [200, {}, ["from custom.ru"]] }
    RUBY

    Dir.chdir(dir) { server.call(config: "custom.ru") }

    _status, _headers, body = rack_server.options[:app].call({})
    expect(read(body)).to eq("from custom.ru")
  end

  context "when the app has code reloading disabled" do
    let(:code_reloading) { false }

    it "warns and serves the app unwrapped" do
      call

      expect(stderr.string).to include("`config.code_reloading` is false")
      expect(rack_server.options[:app]).not_to be_a(Hanami::Reloader::Middleware)
      expect(rack_server.options[:app].call({})).to eq([200, {}, ["from config.ru"]])
    end
  end
end

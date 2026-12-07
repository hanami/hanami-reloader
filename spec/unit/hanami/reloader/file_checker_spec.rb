# frozen_string_literal: true

require "tmpdir"
require "fileutils"

RSpec.describe Hanami::Reloader::FileChecker do
  subject(:file_checker) { described_class.new(root: dir) }

  let(:dir) { Pathname(Dir.mktmpdir) }

  after { FileUtils.rm_rf(dir) }

  def write(path, content = "# frozen_string_literal: true\n")
    full = dir.join(path)
    full.dirname.mkpath
    full.write(content)
    full
  end

  # mtime has one-second granularity on some filesystems, so move times explicitly rather than
  # relying on the clock advancing between writes.
  def touch(path, offset: 10)
    full = dir.join(path)
    time = Time.now + offset
    File.utime(time, time, full)
  end

  before { write("app/greeter.rb") }

  describe "#updated?" do
    it "is false when nothing has changed" do
      expect(file_checker.updated?).to be(false)
    end

    it "is true when a watched file is modified" do
      file_checker
      touch("app/greeter.rb")

      expect(file_checker.updated?).to be(true)
    end

    it "is true when a watched file is added" do
      file_checker
      write("app/farewell.rb")
      touch("app/farewell.rb")

      expect(file_checker.updated?).to be(true)
    end

    it "is true when a watched file is deleted" do
      file_checker
      FileUtils.rm(dir.join("app/greeter.rb"))

      expect(file_checker.updated?).to be(true)
    end

    it "is true when a watched file is renamed" do
      file_checker
      FileUtils.mv(dir.join("app/greeter.rb"), dir.join("app/welcomer.rb"))

      expect(file_checker.updated?).to be(true)
    end

    it "is true when a watched file's mtime moves backwards" do
      write("app/farewell.rb")
      touch("app/farewell.rb", offset: 10)
      file_checker

      # Older than the newest file, such as a file restored from a backup.
      touch("app/greeter.rb", offset: -100)

      expect(file_checker.updated?).to be(true)
    end

    it "watches config, lib and slices as well as app" do
      %w[config/routes.rb lib/thing.rb slices/main/action.rb].each do |path|
        w = described_class.new(root: dir)
        write(path)
        touch(path)

        expect(w.updated?).to be(true), "expected a change in #{path} to be seen"
      end
    end

    it "sees template files, not just Ruby" do
      file_checker
      write("app/templates/home.html.erb", "<h1>hi</h1>")
      touch("app/templates/home.html.erb")

      expect(file_checker.updated?).to be(true)
    end

    it "sees any file in a templates dir, whatever its extension" do
      %w[
        app/templates/feed.json.yajl
        app/templates/sitemap.xml.builder
        slices/main/templates/home.html.liquid
        slices/main/slices/admin/templates/layouts/app.html.mustache
      ].each do |path|
        w = described_class.new(root: dir)
        write(path, "content")
        touch(path)

        expect(w.updated?).to be(true), "expected a change in #{path} to be seen"
      end
    end

    it "does not see files with other extensions outside templates dirs" do
      file_checker
      write("app/assets/app.js", "content")
      touch("app/assets/app.js")

      expect(file_checker.updated?).to be(false)
    end

    it "does not see a change to a templates dir itself, such as an editor adding a swap file" do
      write("app/templates/layouts/app.html.erb", "<h1>hi</h1>")
      file_checker
      write("app/templates/layouts/.app.html.erb.swp", "swap")
      touch("app/templates/layouts")

      expect(file_checker.updated?).to be(false)
    end

    it "sees YAML files, such as translations" do
      %w[config/i18n/en.yml slices/main/config/i18n/en.yaml].each do |path|
        w = described_class.new(root: dir)
        write(path, "key: value\n")
        touch(path)

        expect(w.updated?).to be(true), "expected a change in #{path} to be seen"
      end
    end

    it "ignores files outside the watched directories" do
      file_checker
      write("node_modules/pkg/index.rb")
      write("public/assets/app.rb")
      touch("node_modules/pkg/index.rb")
      touch("public/assets/app.rb")

      expect(file_checker.updated?).to be(false)
    end

    context "with configured dirs" do
      subject(:file_checker) { described_class.new(root: dir, dirs: dirs) }

      let(:dirs) { %w[app config lib slices auth_app] }

      it "sees a change in an added directory" do
        write("auth_app/rodauth_app.rb")
        file_checker
        touch("auth_app/rodauth_app.rb")

        expect(file_checker.updated?).to be(true)
      end

      it "sees a file added to a directory that did not exist when the server started" do
        file_checker
        write("auth_app/rodauth_app.rb")

        expect(file_checker.updated?).to be(true)
      end

      it "applies the same extension rules as the default directories" do
        file_checker
        write("auth_app/assets/app.js", "content")
        write("auth_app/templates/login.html.liquid", "content")

        expect(file_checker.updated?).to be(true)

        file_checker.commit!
        touch("auth_app/assets/app.js")

        expect(file_checker.updated?).to be(false)
      end

      it "still watches the default directories that are kept" do
        file_checker
        touch("app/greeter.rb")

        expect(file_checker.updated?).to be(true)
      end

      it "does not watch a default directory that is left out" do
        checker = described_class.new(root: dir, dirs: %w[auth_app])
        touch("app/greeter.rb")

        expect(checker.updated?).to be(false)
      end

      it "accepts absolute paths and Pathnames" do
        other = Pathname(Dir.mktmpdir)
        other.join("thing.rb").write("")
        checker = described_class.new(root: dir, dirs: [other, other.to_s])

        time = Time.now + 10
        File.utime(time, time, other.join("thing.rb"))

        expect(checker.updated?).to be(true)
      ensure
        FileUtils.remove_entry(other)
      end

      it "still leaves config/app.rb to restart_required, however config is spelled" do
        write("config/app.rb")
        checker = described_class.new(root: dir, dirs: %w[./config config/])
        touch("config/app.rb")

        expect(checker.updated?).to be(false)
        expect(checker.restart_required).to eq(["config/app.rb"])
      end

      it "sees a change in a directory whose name has glob characters" do
        write("auth[app]/rodauth_app.rb")
        checker = described_class.new(root: dir, dirs: %w[auth[app]])
        touch("auth[app]/rodauth_app.rb")

        expect(checker.updated?).to be(true)
      end
    end

    context "when the root path has glob characters" do
      # `Dir.mktmpdir` strips glob characters from its prefix, so make the dir inside it instead.
      let(:dir) { Pathname(Dir.mktmpdir).join("my[app]{a,b}").tap(&:mkpath) }

      after { FileUtils.rm_rf(dir.parent) }

      it "sees a change to a watched file" do
        file_checker
        touch("app/greeter.rb")

        expect(file_checker.updated?).to be(true)
      end

      it "does not treat settings files as reloadable" do
        write("config/settings/default.yml", "key: value\n")
        file_checker
        touch("config/settings/default.yml")

        expect(file_checker.updated?).to be(false)
      end
    end

    it "does not treat config/app.rb as reloadable, since a reload cannot apply it" do
      write("config/app.rb")
      w = described_class.new(root: dir)
      touch("config/app.rb")

      expect(w.updated?).to be(false)
      expect(w.restart_required).to eq(["config/app.rb"])
    end

    it "does not treat settings files as reloadable, since a reload cannot apply them" do
      write("config/settings/default.yml", "key: value\n")
      w = described_class.new(root: dir)
      touch("config/settings/default.yml")

      expect(w.updated?).to be(false)
      expect(w.restart_required).to eq(["config/settings/default.yml"])
    end

    it "keeps reporting a change until it is committed" do
      file_checker
      touch("app/greeter.rb")

      expect(file_checker.updated?).to be(true)
      expect(file_checker.updated?).to be(true)

      file_checker.commit!

      expect(file_checker.updated?).to be(false)
    end
  end

  describe "#commit!" do
    it "keeps reporting a change made after the last check, since the reload may have missed it" do
      file_checker
      touch("app/greeter.rb", offset: 10)
      file_checker.updated?

      # Saved while the reload is running, between the check and the commit.
      touch("app/greeter.rb", offset: 20)
      file_checker.commit!

      expect(file_checker.updated?).to be(true)
    end
  end

  describe "#failed!" do
    it "stops reporting the change that failed, so it is not retried on every request" do
      file_checker
      touch("app/greeter.rb")

      expect(file_checker.updated?).to be(true)

      file_checker.failed!

      expect(file_checker.updated?).to be(false)
    end

    it "reports again as soon as the files change, so a fix is picked up" do
      file_checker
      touch("app/greeter.rb", offset: 10)
      file_checker.updated?
      file_checker.failed!

      touch("app/greeter.rb", offset: 20)

      expect(file_checker.updated?).to be(true)
    end

    it "reports a return to the committed state, since the failed reload tore the app down" do
      file_checker
      write("app/broken.rb")
      file_checker.updated?
      file_checker.failed!

      FileUtils.rm(dir.join("app/broken.rb"))

      expect(file_checker.updated?).to be(true)
    end

    it "does not commit, so the change is still outstanding" do
      file_checker
      touch("app/greeter.rb", offset: 10)
      file_checker.updated?
      file_checker.failed!

      # Reverting to the state that was last committed is a change too, and must be seen.
      touch("app/greeter.rb", offset: 20)
      expect(file_checker.updated?).to be(true)

      file_checker.commit!
      file_checker.failed!

      expect(file_checker.updated?).to be(false)
    end
  end

  describe "#restart_required" do
    before { write("config/app.rb") }

    it "is empty when nothing has changed" do
      expect(file_checker.restart_required).to be_empty
    end

    it "names the changed file, and reports it once" do
      file_checker
      touch("config/app.rb")

      expect(file_checker.restart_required).to eq(["config/app.rb"])
      expect(file_checker.restart_required).to be_empty
    end

    it "reports a change to the Gemfile" do
      write("Gemfile")
      checker = described_class.new(root: dir)
      touch("Gemfile")

      expect(checker.restart_required).to eq(["Gemfile"])
    end

    it "reports changes to .env files" do
      paths = %w[.env .env.local .env.development .env.development.local]
      paths.each { |path| write(path, "KEY=value\n") }
      checker = described_class.new(root: dir)

      paths.each { |path| touch(path) }

      expect(checker.restart_required).to match_array(paths)
    end

    it "reports a .env file that is created after the server starts" do
      checker = described_class.new(root: dir)
      write(".env.local", "KEY=value\n")

      expect(checker.restart_required).to eq([".env.local"])
    end

    it "reports a .env file that is deleted, since its values stay in ENV" do
      write(".env.local", "KEY=value\n")
      checker = described_class.new(root: dir)
      FileUtils.rm(dir.join(".env.local"))

      expect(checker.restart_required).to eq([".env.local"])
      expect(checker.restart_required).to be_empty
    end

    it "reports changes to settings files" do
      paths = %w[config/settings/default.yml config/settings/development.yml]
      paths.each { |path| write(path, "key: value\n") }
      checker = described_class.new(root: dir)

      paths.each { |path| touch(path) }

      expect(checker.restart_required).to match_array(paths)
    end

    it "reports a settings file that is created after the server starts" do
      checker = described_class.new(root: dir)
      write("config/settings/development.yml", "key: value\n")

      expect(checker.restart_required).to eq(["config/settings/development.yml"])
    end

    it "reports a settings file that is deleted, since its values stay loaded" do
      write("config/settings/development.yml", "key: value\n")
      checker = described_class.new(root: dir)
      FileUtils.rm(dir.join("config/settings/development.yml"))

      expect(checker.restart_required).to eq(["config/settings/development.yml"])
      expect(checker.restart_required).to be_empty
    end

    it "ignores files that only start with .env, such as direnv's .envrc" do
      write(".envrc", "export KEY=value\n")
      checker = described_class.new(root: dir)
      touch(".envrc")

      expect(checker.restart_required).to be_empty
    end

    it "tracks each file separately, so one change does not mask another" do
      write("Gemfile")
      checker = described_class.new(root: dir)

      touch("config/app.rb", offset: 10)
      expect(checker.restart_required).to eq(["config/app.rb"])

      touch("Gemfile", offset: 20)
      expect(checker.restart_required).to eq(["Gemfile"])
    end
  end
end

# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "tmpdir"
require "yaml"
require_relative "../_plugins/validate_data"

# Builds the real site, or a variant with edited data, into a temp dir so tests can
# inspect the generated HTML and CSS (spec §7, §9).
module SiteBuild
  ROOT = File.expand_path("..", __dir__)
  TMP = File.join(ROOT, "test", "tmp")

  module_function

  def build(overrides = {})
    destination = Dir.mktmpdir("site-")
    Jekyll.logger.log_level = :error
    config = Jekyll.configuration(
      { "source" => ROOT, "destination" => destination, "quiet" => true }.merge(overrides)
    )
    Jekyll::Site.new(config).process
    destination
  end

  def default
    @default ||= build
  end

  def load_data(dir = File.join(ROOT, "_data"))
    Dir[File.join(dir, "*.yml")].to_h { |file| [File.basename(file, ".yml"), YAML.load_file(file)] }
  end

  # Jekyll only reads data_dir inside the source, so the edited copy goes under test/tmp.
  def build_with_data
    data = load_data
    yield data
    FileUtils.mkdir_p(TMP)
    dir = Dir.mktmpdir("data-", TMP)
    data.each { |name, content| File.write(File.join(dir, "#{name}.yml"), YAML.dump(content)) }
    build("data_dir" => dir.delete_prefix("#{ROOT}/"))
  ensure
    FileUtils.rm_rf(dir) if dir
  end
end

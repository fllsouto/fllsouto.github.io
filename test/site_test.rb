# frozen_string_literal: true

require "minitest/autorun"
require_relative "site_build"

class SiteTest < Minitest::Test
  def test_builds_and_renders_the_name
    html = File.read(File.join(SiteBuild.default, "index.html"))
    assert_includes html, "<h1>Fellipe Souto</h1>"
  end
end

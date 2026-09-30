# frozen_string_literal: true

require "minitest/autorun"
require_relative "site_build"

class SiteTest < Minitest::Test
  def html
    @html ||= File.read(File.join(SiteBuild.default, "index.html"))
  end

  def test_single_h1_with_the_name
    assert_equal 1, html.scan("<h1").size
    assert_includes html, "<h1>Fellipe Souto</h1>"
  end

  def test_sections_appear_in_spec_order
    ids = %w[about impact stack career projects teaching work-with-me education]
    positions = ids.map { |id| html.index(%(<section id="#{id}">)) }
    refute_includes positions, nil
    assert_equal positions.sort, positions
  end

  def test_counts_jobs_projects_and_services
    assert_equal 9, html.scan('<article class="job">').size
    assert_equal 2, html.scan('<article class="card project-card">').size
    assert_equal 3, html.scan('<article class="card service">').size
  end

  def test_logo_badges_inline_an_icon_and_text_badges_do_not
    assert_match(%r{<li class="tech"><svg class="icon"[^>]*><path d="[^"]+"\s*/></svg>\s*<span>Python</span></li>}, html)
    assert_includes html, '<li class="tech"><span>Azure</span></li>'
  end

  def test_practices_are_plain_text
    assert_includes html, "Agile · DDD · Clean Code &amp; Architecture · TDD/BDD"
  end

  def test_inline_markdown_is_rendered_in_now
    assert_includes html, "<strong>Data Meaning</strong>"
  end

  def test_only_licensed_teaching_repos_are_links
    assert_includes html, 'href="https://github.com/fllsouto/2espw-2024-dddjava"'
    assert_includes html, "<code>fj22</code>"
    refute_includes html, 'href="https://github.com/fllsouto/fj22"'
  end

  def test_stylesheet_and_fonts_are_published
    css = File.read(File.join(SiteBuild.default, "assets/css/main.css"))
    fonts = css.scan(%r{url\(["']?\.\./fonts/([^"')]+)["']?\)}).flatten
    assert_equal %w[newsreader.woff2 press-start-2p.woff2 public-sans.woff2], fonts.sort
    fonts.each do |font|
      assert File.exist?(File.join(SiteBuild.default, "assets/fonts", font)), "missing font #{font}"
    end
  end

  def test_no_unrendered_liquid
    refute_match(/\{\{|\{%/, html)
  end

  def test_hero_headline_stays_legible_on_phones
    css = File.read(File.join(SiteBuild.default, "assets/css/main.css"))
    block = css.scan(/\.hero \.headline\{([^}]*)\}/).flatten.find { |b| b.include?("font-size") }
    refute_nil block, "missing a .hero .headline font-size rule"
    floor = block[/font-size:\s*clamp\(\s*([\d.]+)rem/, 1]
    assert floor && floor.to_f >= 0.6, "headline font-size floor is #{floor.inspect}rem; phones need at least 0.6rem"
  end

  def test_repo_tooling_is_not_published
    %w[Gemfile Gemfile.lock README.md package.json test].each do |path|
      refute File.exist?(File.join(SiteBuild.default, path)), "#{path} should not be published"
    end
  end
end

class EscapingTest < Minitest::Test
  def test_project_text_is_html_escaped
    destination = SiteBuild.build_with_data do |data|
      data["projects"][0]["summary"] = "Tom & Jerry <script>alert(1)</script>"
    end
    html = File.read(File.join(destination, "index.html"))
    assert_includes html, "Tom &amp; Jerry &lt;script&gt;alert(1)&lt;/script&gt;"
    refute_includes html, "<script>alert(1)"
  end

  def test_prose_fields_escape_html_but_render_inline_markdown
    destination = SiteBuild.build_with_data do |data|
      data["profile"]["now"][0] = "Tom & Jerry <script>alert(1)</script> **bold**"
      data["profile"]["impact"][0]["text"] = "scanning via **Databricks** and [docs](https://example.com)"
    end
    html = File.read(File.join(destination, "index.html"))
    assert_includes html, "Tom &amp; Jerry &lt;script&gt;alert(1)&lt;/script&gt; <strong>bold</strong>"
    assert_includes html, 'scanning via <strong>Databricks</strong> and <a href="https://example.com">docs</a>'
    refute_includes html, "<script>alert(1)"
  end
end

class BannerMarkupTest < Minitest::Test
  def test_hero_loads_the_banner_module
    html = File.read(File.join(SiteBuild.default, "index.html"))
    assert_includes html, '<canvas id="banner" class="banner" aria-hidden="true"></canvas>'
    assert_includes html, '<script type="module" src="/assets/js/banner.js"></script>'
    assert File.exist?(File.join(SiteBuild.default, "assets/js/wind-field.js"))
  end
end

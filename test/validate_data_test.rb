# frozen_string_literal: true

require "minitest/autorun"
require_relative "site_build"

class ValidateDataTest < Minitest::Test
  def data
    @data ||= SiteBuild.load_data
  end

  def assert_invalid(expected_message)
    broken = Marshal.load(Marshal.dump(data))
    yield broken
    error = assert_raises(DataValidator::Error) { DataValidator.validate!(broken) }
    assert_includes error.message, expected_message
  end

  def test_accepts_the_real_data
    assert_same data, DataValidator.validate!(data)
  end

  def test_rejects_missing_tech_map
    assert_invalid("tech.yml must map technology labels") { |d| d.delete("tech") }
  end

  def test_rejects_unknown_label_in_stack_area
    assert_invalid('stack.yml area #1 (Languages): unknown technology "Pyton"') do |d|
      d["stack"]["areas"][0]["items"] << "Pyton"
    end
  end

  def test_rejects_blank_timeline_field
    assert_invalid("timeline.yml entry #3 (Zup Innovation): missing required field(s) role") do |d|
      d["timeline"][2]["role"] = "  "
    end
  end

  def test_rejects_project_stack_written_as_a_string
    assert_invalid("projects.yml entry #2 (Dining Philosophers: Actor Model): stack must be a non-empty list") do |d|
      d["projects"][1]["stack"] = "Scala, Akka"
    end
  end

  def test_rejects_repo_pasted_as_url
    assert_invalid("repo must look like owner/name") do |d|
      d["projects"][0]["repo"] = "https://github.com/binary-forge-it/purple-authorizer"
    end
  end

  def test_rejects_non_boolean_licensed_flag
    assert_invalid("teaching.yml course #2 (FJ-21) repo fj21-tarefas: licensed must be true or false") do |d|
      d["teaching"]["courses"][1]["repos"][0]["licensed"] = "yes"
    end
  end

  def test_rejects_unknown_label_in_teaching
    assert_invalid('teaching.yml course #8 (JS-46 (React & Redux)): unknown technology "Vue"') do |d|
      d["teaching"]["courses"][7]["tech"] << "Vue"
    end
  end

  def test_rejects_missing_profile_field
    assert_invalid("profile.yml: missing required field(s) headline") { |d| d["profile"].delete("headline") }
  end

  def test_rejects_empty_practices
    assert_invalid("stack.yml: practices must be a non-empty list") { |d| d["stack"]["practices"] = [] }
  end

  def icons_dir
    File.join(SiteBuild::ROOT, "_includes", "icons")
  end

  def test_accepts_the_real_data_with_the_icon_check
    assert_same data, DataValidator.validate!(data, icons_dir: icons_dir)
  end

  def test_rejects_a_logo_slug_without_a_local_icon
    broken = Marshal.load(Marshal.dump(data))
    broken["tech"]["Vue"] = "vuedotjs"
    broken["teaching"]["courses"][7]["tech"] << "Vue"
    error = assert_raises(DataValidator::Error) { DataValidator.validate!(broken, icons_dir: icons_dir) }
    assert_includes error.message, "tech.yml Vue: no icon _includes/icons/vuedotjs.svg"
    assert_includes error.message, "simple-icons 16.33.0"
  end
end

class DataValidationBuildTest < Minitest::Test
  def test_build_fails_on_unknown_technology
    error = assert_raises(DataValidator::Error) do
      SiteBuild.build_with_data { |data| data["timeline"][1]["stack"] << "Scalla" }
    end
    assert_includes error.message, "timeline.yml entry #2 (Campspot)"
    assert_includes error.message, "add it to _data/tech.yml"
  end
  def test_build_explains_a_missing_icon_instead_of_a_liquid_error
    error = assert_raises(DataValidator::Error) do
      SiteBuild.build_with_data do |data|
        data["tech"]["Vue"] = "vuedotjs"
        data["stack"]["areas"][2]["items"] << "Vue"
      end
    end
    assert_includes error.message, "no icon _includes/icons/vuedotjs.svg"
  end
end

# frozen_string_literal: true

# Validates the content data in _data/ (spec §5.7). Jekyll runs it on every build, so a bad
# edit fails the Actions run and the live page stays as it was. The README generator
# (gh-portifolio/tools/readme/build_readme.rb) requires this file and runs the same checks.
module DataValidator
  class Error < StandardError; end

  REPO_FORMAT = %r{\A[\w.-]+/[\w.-]+\z}
  REPO_NAME = /\A[\w.-]+\z/
  ICON_SOURCE = "simple-icons 16.33.0 (see _includes/icons/SOURCE.txt)"

  module_function

  # icons_dir: when given, every logo slug in tech.yml must have <icons_dir>/<slug>.svg.
  def validate!(data, icons_dir: nil)
    tech = data["tech"]
    unless tech.is_a?(Hash) && !tech.empty?
      raise Error, "tech.yml must map technology labels to a simple-icons slug or null"
    end

    validate_icons(tech, icons_dir) if icons_dir
    validate_profile(data["profile"])
    validate_stack(data["stack"], tech)
    validate_timeline(data["timeline"], tech)
    validate_projects(data["projects"], tech)
    validate_teaching(data["teaching"], tech)
    data
  end

  def validate_icons(tech, icons_dir)
    tech.each do |label, slug|
      next if slug.nil? || File.exist?(File.join(icons_dir, "#{slug}.svg"))

      raise Error, "tech.yml #{label}: no icon _includes/icons/#{slug}.svg; fetch it from #{ICON_SOURCE} or set it to null"
    end
  end

  def validate_profile(profile)
    require_fields(profile, %w[name headline links about currently now impact services education pt_br], "profile.yml")
    require_fields(profile["links"], %w[portfolio github linkedin email company], "profile.yml links")
    require_fields(profile["links"]["company"], %w[name url], "profile.yml links.company")
    %w[now impact education].each { |field| require_list(profile[field], "profile.yml", field) }
    profile["impact"].each_with_index do |item, i|
      require_fields(item, %w[title text], "profile.yml impact ##{i + 1}")
    end
    require_fields(profile["services"], %w[intro short items], "profile.yml services")
    require_list(profile["services"]["items"], "profile.yml services", "items")
    profile["services"]["items"].each_with_index do |item, i|
      require_fields(item, %w[title text], "profile.yml services item ##{i + 1}")
    end
    require_fields(profile["pt_br"], %w[headline summary services], "profile.yml pt_br")
  end

  def validate_stack(stack, tech)
    require_fields(stack, %w[areas practices], "stack.yml")
    require_list(stack["areas"], "stack.yml", "areas")
    stack["areas"].each_with_index do |area, i|
      where = "stack.yml area ##{i + 1} (#{name_of(area, 'area')})"
      require_fields(area, %w[area items], where)
      require_list(area["items"], where, "items")
      require_known_tech(area["items"], tech, where)
    end
    require_list(stack["practices"], "stack.yml", "practices")
  end

  def validate_timeline(timeline, tech)
    require_list(timeline, "timeline.yml", "the file")
    timeline.each_with_index do |job, i|
      where = "timeline.yml entry ##{i + 1} (#{name_of(job, 'company')})"
      require_fields(job, %w[period role company field stack], where)
      require_list(job["stack"], where, "stack")
      require_known_tech(job["stack"], tech, where)
    end
  end

  def validate_projects(projects, tech)
    require_list(projects, "projects.yml", "the file")
    projects.each_with_index do |project, i|
      where = "projects.yml entry ##{i + 1} (#{name_of(project, 'name')})"
      require_fields(project, %w[name repo year context summary stack], where)
      require_list(project["stack"], where, "stack")
      unless project["repo"].to_s.match?(REPO_FORMAT)
        raise Error, "#{where}: repo must look like owner/name, got #{project['repo'].inspect}"
      end
      require_known_tech(project["stack"], tech, where)
    end
  end

  def validate_teaching(teaching, tech)
    require_fields(teaching, %w[intro short courses], "teaching.yml")
    require_list(teaching["courses"], "teaching.yml", "courses")
    teaching["courses"].each_with_index do |course, i|
      where = "teaching.yml course ##{i + 1} (#{name_of(course, 'course')})"
      require_fields(course, %w[course school tech repos], where)
      require_list(course["tech"], where, "tech")
      require_known_tech(course["tech"], tech, where)
      require_list(course["repos"], where, "repos")
      course["repos"].each do |repo|
        require_fields(repo, %w[name], "#{where} repo")
        unless repo["name"].to_s.match?(REPO_NAME)
          raise Error, "#{where} repo #{repo['name'].inspect}: name must be a bare repository name"
        end
        unless [true, false].include?(repo["licensed"])
          raise Error, "#{where} repo #{repo['name']}: licensed must be true or false"
        end
      end
    end
  end

  def require_fields(entry, fields, where)
    raise Error, "#{where}: must be a mapping of fields" unless entry.is_a?(Hash)

    missing = fields.reject { |field| present?(entry[field]) }
    raise Error, "#{where}: missing required field(s) #{missing.join(', ')}" unless missing.empty?
  end

  def require_list(value, where, field)
    raise Error, "#{where}: #{field} must be a non-empty list" unless value.is_a?(Array) && !value.empty?
  end

  def require_known_tech(labels, tech, where)
    unknown = labels.reject { |label| tech.key?(label) }
    return if unknown.empty?

    raise Error, "#{where}: unknown technology #{unknown.map(&:inspect).join(', ')}; add it to _data/tech.yml"
  end

  def present?(value)
    !value.nil? && !value.to_s.strip.empty?
  end

  def name_of(entry, key)
    (entry.is_a?(Hash) && entry[key]) || "unnamed"
  end
end

if defined?(Jekyll::Hooks)
  Jekyll::Hooks.register :site, :post_read do |site|
    DataValidator.validate!(site.data, icons_dir: site.in_source_dir("_includes", "icons"))
  end
end

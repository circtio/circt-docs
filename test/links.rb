# frozen_string_literal: true

# Check links offline, including other repositories when a workspace is given.
require 'pathname'
require 'uri'

DOCS = Pathname.new(__dir__).parent
WORKSPACE = Pathname.new(ARGV.fetch(0)).expand_path if ARGV.any?
ORG = %r{\Ahttps://github\.com/circtio/([^/]+)(?:/(?:blob|tree)/main(?:/(.*))?)?\z}

def prose(path)
  fenced = false
  path.each_line.with_index(1) do |line, number|
    if line.match?(/^\s*(?:```|~~~)/)
      fenced = !fenced
    elsif !fenced
      yield line, number
    end
  end
end

def headings(path)
  ids = []
  prose(path) do |line, _|
    next unless line.start_with?('#')

    id = line.downcase.strip.gsub(/[^\p{L}\p{N}_ -]/, '').strip.tr(' ', '-')
    suffix = 0
    suffix += 1 while ids.include?(suffix.zero? ? id : "#{id}-#{suffix}")
    ids << (suffix.zero? ? id : "#{id}-#{suffix}")
  end
  ids
end

def resolve(path, url)
  return path if url.empty?

  if defined?(WORKSPACE) && (match = ORG.match(url))
    project, file = match.captures
    root = project == 'circt-workspace' ? WORKSPACE : WORKSPACE.join('packages', project)
    return root.join(file || 'README.md')
  end
  return if url.match?(%r{\A(?:[a-z]+:|//)})

  path.dirname.join(url).cleanpath
end

guides = DOCS.glob('{*.md,docs/**/*.md}')
if defined?(WORKSPACE)
  guides += WORKSPACE.glob('{README.md,CHANGELOG.md,packages/*/README.md}')
end

anchors = Hash.new { |cache, path| cache[path] = headings(path) }
errors = []
count = 0
guides.uniq.each do |path|
  prose(path) do |line, number|
    line.scan(/\]\(([^)\s]+)\)/).flatten.each do |link|
      target, fragment = URI::DEFAULT_PARSER.unescape(link).split('#', 2)
      file = resolve(path, target)
      next unless file

      count += 1
      file = file.join('README.md') if file.directory? && fragment
      valid = file.exist? && (!fragment || (file.extname == '.md' && anchors[file].include?(fragment)))
      errors << "#{path}:#{number} broken link #{link}" unless valid
    end
  end
end
abort errors.join("\n") unless errors.empty?
puts "Verified #{count} links across #{guides.uniq.size} guides."

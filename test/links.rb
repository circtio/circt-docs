# frozen_string_literal: true

# Check links offline, including other repositories when a workspace is given.
require 'pathname'
require 'uri'

DOCS = Pathname.new(__dir__).parent.realpath
PUBLIC_ROOT = DOCS.join('docs/public')
WORKSPACE = Pathname.new(ARGV.fetch(0)).realpath if ARGV.any?
SITE = Pathname.new(ARGV.fetch(1)).realpath if ARGV.size > 1
# The website's checks set this to the revision of the books they publish.
BOOKS = Pathname.new(ENV['CIRCT_BOOKS']).realpath if ENV['CIRCT_BOOKS']
BRANCH = %r{\Ahttps://github\.com/skryl/rhdl/(?:blob|tree)/codex/circt-reorg(?:/(.*))?\z}
ORG = %r{\Ahttps://github\.com/circtio/([^/]+)(?:/(?:blob|tree)/(?:main|codex/chisel-parity)(?:/(.*))?)?\z}

def prose(path)
  fenced = false
  path.each_line(encoding: 'UTF-8').with_index(1) do |line, number|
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
    ids.concat(line.scan(/<a\b[^>]*?\b(?:name|id)=["']([^"']+)["']/i).flatten)
    next unless line.start_with?('#')

    text = line.sub(/^#+\s+/, '').gsub(/\[([^\]]+)\]\([^)]+\)/, '\1')
    id = text.strip.downcase.gsub(/[^\p{L}\p{N}_ -]/, '').tr(' ', '-')
    suffix = 0
    suffix += 1 while ids.include?(suffix.zero? ? id : "#{id}-#{suffix}")
    ids << (suffix.zero? ? id : "#{id}-#{suffix}")
  end
  ids
end

def resolve(path, url)
  return path if url.empty?

  if defined?(WORKSPACE)
    if (match = BRANCH.match(url))
      return WORKSPACE.join(match[1] || 'README.md')
    elsif (match = ORG.match(url))
      project, file = match.captures
      # The website and the books are not workspace packages.
      if project == 'circt-io'
        return SITE.join(file || 'README.md') if defined?(SITE)

        return
      end
      if project == 'circt-books'
        return BOOKS.join(file || 'README.md') if defined?(BOOKS)

        return
      end
      root = project == 'circt-workspace' ? WORKSPACE : WORKSPACE.join('packages', project)
      return root.join(file || 'README.md')
    end
  end
  return if url.match?(%r{\A(?:[a-z]+:|//)})

  path.dirname.join(url).cleanpath
end

guides = DOCS.glob('{*.md,docs/**/*.md}')
if defined?(WORKSPACE)
  patterns = %w[
    README.md AGENTS.md CHANGELOG.md diagrams/README.md
    examples/*/README.md examples/*/software/README.md examples/*/software/linux_patches/README.md
    packages/*/README.md packages/*/gems/*/README.md packages/circt-js/*/README.md docs/*.md
  ]
  guides.concat(patterns.flat_map { |pattern| WORKSPACE.glob(pattern) })
end
# The root docs link and packages/circt-docs/docs name the same guides.
guides = guides.map(&:realpath).uniq

anchors = Hash.new { |cache, path| cache[path] = headings(path) }
lines = Hash.new { |cache, path| cache[path] = path.each_line.count }
errors = []
count = 0
guides.each do |path|
  published = path.to_s.start_with?("#{PUBLIC_ROOT}/")
  if published
    source = path.read(encoding: 'UTF-8')
    errors << "#{path}: missing page title" unless source.match?(/\A---\n(?:.*\n)*?title: \S/)
    if source.match?(%r{^\s*(?:```|~~~)(?:js|javascript|ts|typescript|python|py|rust|scala)\b|circt-(?:js|rs)\b}i)
      errors << "#{path}: move unreleased frontend examples to docs/contributing"
    end
  end
  prose(path) do |line, number|
    # The same sources render on GitHub and in Quartz. The landing page
    # and linked block diagrams use HTML anchors inside Markdown.
    line.scan(%r{\]\(([^)\s]+)\)|<(?:a|img)\b[^>]*?\b(?:href|src)=["']([^"']+)["']}i).flatten.compact.each do |link|
      target, fragment = URI::DEFAULT_PARSER.unescape(link).split('#', 2)
      file = resolve(path, target)
      next unless file

      count += 1
      if published && !target.start_with?('https://') && !file.to_s.start_with?("#{PUBLIC_ROOT}/")
        errors << "#{path}:#{number} relative link outside the published tree #{link}"
        next
      end
      file = file.join('README.md') if file.directory? && fragment
      # GitHub cannot follow links through directory symlinks in the tree.
      if file.exist? && file.dirname.realpath != file.dirname
        errors << "#{path}:#{number} link through a directory symlink #{link} (use #{file.realpath})"
        next
      end
      valid = if !file.exist?
                false
              elsif !fragment
                true
              elsif file.file? && (range = /\AL(\d+)(?:-L(\d+))?\z/.match(fragment))
                first = range[1].to_i
                last = (range[2] || first).to_i
                first.positive? && first <= last && last <= lines[file]
              else
                file.extname == '.md' && anchors[file].include?(fragment)
              end
      errors << "#{path}:#{number} broken link #{link}" unless valid
    end
  end
end
abort errors.join("\n") unless errors.empty?
puts "Verified #{count} links across #{guides.size} guides."

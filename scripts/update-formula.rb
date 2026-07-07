#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "net/http"
require "rubygems"
require "uri"

ROOT = File.expand_path("..", __dir__)
FORMULA = File.join(ROOT, "Formula", "bash-pinyin-completion-rs.rb")
UPSTREAM_REPO = "AOSC-Dev/bash-pinyin-completion-rs"
UPSTREAM_GIT = "https://github.com/#{UPSTREAM_REPO}.git"

def github_get(path)
  uri = URI("https://api.github.com#{path}")
  request = Net::HTTP::Get.new(uri)
  request["Accept"] = "application/vnd.github+json"
  request["X-GitHub-Api-Version"] = "2022-11-28"

  token = ENV["GITHUB_TOKEN"] || ENV["GH_TOKEN"]
  request["Authorization"] = "Bearer #{token}" if token && !token.empty?

  response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
    http.request(request)
  end

  case response
  when Net::HTTPSuccess
    JSON.parse(response.body)
  when Net::HTTPNotFound
    nil
  else
    abort "GitHub API request failed: #{uri} returned #{response.code} #{response.message}"
  end
end

def stable_version(tag)
  value = tag.sub(/\Av/, "")
  return nil if value.include?("-")

  Gem::Version.new(value)
rescue ArgumentError
  nil
end

def latest_tag_from_git
  lines = IO.popen(["git", "ls-remote", "--tags", "--refs", UPSTREAM_GIT], &:read)
  candidates = lines.each_line.map do |line|
    _sha, ref = line.split
    tag = ref&.delete_prefix("refs/tags/")
    version = stable_version(tag.to_s)
    [version, tag] if version
  end.compact

  abort "No usable upstream tags found for #{UPSTREAM_GIT}" if candidates.empty?

  candidates.max_by(&:first)[1]
end

def latest_upstream_tag
  if ENV["ALLOW_PRERELEASE"] == "1"
    releases = github_get("/repos/#{UPSTREAM_REPO}/releases")
    release = releases&.find { |item| !item["draft"] }
    return release["tag_name"] if release
  else
    release = github_get("/repos/#{UPSTREAM_REPO}/releases/latest")
    return release["tag_name"] if release
  end

  latest_tag_from_git
end

def tag_revision(tag)
  encoded_tag = URI.encode_www_form_component(tag)
  ref = github_get("/repos/#{UPSTREAM_REPO}/git/ref/tags/#{encoded_tag}")

  if ref
    object = ref.fetch("object")
    return object.fetch("sha") if object.fetch("type") == "commit"

    tag_object = github_get("/repos/#{UPSTREAM_REPO}/git/tags/#{object.fetch("sha")}")
    return tag_object.fetch("object").fetch("sha") if tag_object
  end

  refs = IO.popen(
    ["git", "ls-remote", "--tags", UPSTREAM_GIT, "refs/tags/#{tag}", "refs/tags/#{tag}^{}"],
  ) { |io| io.read }
  peeled = refs.each_line.find { |line| line.include?("^{}") }
  selected = peeled || refs.each_line.first
  abort "Unable to resolve upstream tag revision: #{tag}" unless selected

  selected.split.first
end

def current_tag
  return nil unless File.exist?(FORMULA)

  File.read(FORMULA)[/^\s*tag:\s+"([^"]+)"/, 1]
end

def current_revision
  return nil unless File.exist?(FORMULA)

  File.read(FORMULA)[/^\s*revision:\s+"([^"]+)"/, 1]
end

def bottle_block_for(tag, revision)
  return nil unless File.exist?(FORMULA)
  return nil unless current_tag == tag
  return nil unless current_revision == revision

  File.read(FORMULA)[/^  bottle do\n(?:^    .*\n)*^  end\n/m]
end

def needs_rewrite?
  return true unless File.exist?(FORMULA)

  File.read(FORMULA).match?(/^\s*version\s+"/)
end

def render_formula(tag, revision, bottle_block)
  bottle = bottle_block ? "\n#{bottle_block}" : ""

  <<~RUBY
    # frozen_string_literal: true

    # This file is managed by scripts/update-formula.rb.
    class BashPinyinCompletionRs < Formula
      desc "Bash filename completion helper with pinyin matching"
      homepage "https://github.com/AOSC-Dev/bash-pinyin-completion-rs"
      url "https://github.com/AOSC-Dev/bash-pinyin-completion-rs.git",
          tag:      "#{tag}",
          revision: "#{revision}"
      license "GPL-3.0-only"#{bottle}
      head "https://github.com/AOSC-Dev/bash-pinyin-completion-rs.git", branch: "main"

      depends_on "rust" => :build
      depends_on "bash-completion@2"

      def install
        system "cargo", "install", *std_cargo_args
        (etc/"bash_completion.d").install "scripts/bash_pinyin_completion"
      end

      def caveats
        <<~EOS
          Load bash-completion in your bash startup file if you have not already:

            source "\#{HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"

          Pinyin mode can be customized with PINYIN_COMP_MODE, for example:

            export PINYIN_COMP_MODE="Quanpin,ShuangpinXiaohe"
        EOS
      end

      test do
        assert_match "Usage:", shell_output("\#{bin}/bash-pinyin-completion-rs 2>&1", 1)

        candidates = testpath/"candidates"
        candidates.write "\\u4e2d\\u56fd\\nexample\\n"
        assert_equal "\\u4e2d\\u56fd", shell_output("\#{bin}/bash-pinyin-completion-rs zg < \#{candidates}").strip
      end
    end
  RUBY
end

tag = latest_upstream_tag
revision = tag_revision(tag)

if current_tag == tag && current_revision == revision && !needs_rewrite?
  puts "Formula is already up to date at #{tag} (#{revision})."
  exit 0
end

File.write(FORMULA, render_formula(tag, revision, bottle_block_for(tag, revision)))
puts "Updated Formula/bash-pinyin-completion-rs.rb to #{tag} (#{revision})."

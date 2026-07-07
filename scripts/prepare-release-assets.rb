#!/usr/bin/env ruby
# frozen_string_literal: true

require "fileutils"
require "json"

bottles_dir = ARGV.fetch(0, "bottles")
upload_dir = File.join(bottles_dir, "upload")

FileUtils.rm_rf(upload_dir)
FileUtils.mkdir_p(upload_dir)

json_files = Dir[File.join(bottles_dir, "*.json")]
abort "No bottle JSON files found in #{bottles_dir}" if json_files.empty?

json_files.each do |json_file|
  JSON.parse(File.read(json_file)).each_value do |formula|
    formula.fetch("bottle").fetch("tags").each_value do |tag|
      local_filename = tag.fetch("local_filename")
      filename = tag.fetch("filename")

      source = File.join(bottles_dir, local_filename)
      abort "Missing bottle archive #{source}" unless File.exist?(source)

      FileUtils.cp(source, File.join(upload_dir, filename))
    end
  end
end

assets = Dir[File.join(upload_dir, "*.tar.gz")].sort
abort "No release assets prepared in #{upload_dir}" if assets.empty?

puts "Prepared release assets:"
assets.each { |asset| puts "  #{File.basename(asset)}" }

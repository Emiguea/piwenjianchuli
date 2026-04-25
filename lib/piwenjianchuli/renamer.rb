# frozen_string_literal: true

require "pathname"
require "fileutils"

module Piwenjianchuli
  class Renamer
    def initialize(options = {})
      @options = options
      @dry_run = options[:dry_run] || false
      @verbose = options[:verbose] || false
      @conflicts = []
      @results = []
    end

    def rename_files(strategy, paths, options = {})
      files = collect_files(paths, options)
      return [] if files.empty?

      operations = prepare_operations(files, strategy, options)
      detect_conflicts(operations)

      if @conflicts.any?
        raise ConflictError, "Detected #{@conflicts.size} conflict(s):\n#{@conflicts.join("\n")}"
      end

      execute_operations(operations)
      @results
    end

    def collect_files(paths, options = {})
      files = []
      recursive = options[:recursive] || false
      include_files = options[:include] || []
      exclude_files = options[:exclude] || []

      paths.each do |path|
        pathname = Pathname.new(path)
        next unless pathname.exist?

        if pathname.file?
          files << { path: pathname.to_s, original: pathname.to_s } if include_file?(pathname, include_files, exclude_files)
        elsif pathname.directory?
          if recursive
            files += collect_from_directory(pathname, include_files, exclude_files)
          else
            files += pathname.children.select(&:file?).map do |child|
              { path: child.to_s, original: child.to_s } if include_file?(child, include_files, exclude_files)
            end.compact
          end
        end
      end

      sort_files(files, options[:sort] || "name")
    end

    def prepare_operations(files, strategy, options = {})
      operations = []

      files.each_with_index do |file_info, index|
        strategy_options = options.merge(index: index)
        result = strategy.apply(file_info, strategy_options)

        original_path = Pathname.new(file_info[:original])
        new_dirname = result[:dirname] || original_path.dirname
        new_path = new_dirname.join(result[:new_name])

        operations << {
          original: file_info[:original],
          new: new_path.to_s,
          original_pathname: original_path,
          new_pathname: new_path
        }
      end

      operations
    end

    def detect_conflicts(operations)
      @conflicts = []
      new_paths = Hash.new(0)

      operations.each do |op|
        new_paths[op[:new]] += 1
      end

      operations.each do |op|
        if new_paths[op[:new]] > 1
          @conflicts << "Conflict: Multiple files would be renamed to '#{op[:new]}'"
        end

        if op[:original_pathname] != op[:new_pathname] && op[:new_pathname].exist?
          @conflicts << "Conflict: Target file already exists: '#{op[:new]}'"
        end
      end

      @conflicts.uniq!
      @conflicts.any?
    end

    def execute_operations(operations)
      @results = []

      operations.each do |op|
        result = perform_rename(op)
        @results << result
      end

      @results
    end

    def conflicts
      @conflicts.dup
    end

    def results
      @results.dup
    end

    private

    def collect_from_directory(dirname, include_files, exclude_files)
      files = []
      dirname.find do |path|
        next if path.directory?

        files << { path: path.to_s, original: path.to_s } if include_file?(path, include_files, exclude_files)
      end
      files
    end

    def include_file?(pathname, include_files, exclude_files)
      return false if exclude_files.any? { |pattern| File.fnmatch?(pattern, pathname.to_s) }
      return true if include_files.empty?

      include_files.any? { |pattern| File.fnmatch?(pattern, pathname.to_s) }
    end

    def sort_files(files, sort_method)
      case sort_method
      when "name"
        files.sort_by { |f| f[:path] }
      when "name_desc"
        files.sort_by { |f| f[:path] }.reverse
      when "time"
        files.sort_by { |f| File.mtime(f[:path]) }
      when "time_desc"
        files.sort_by { |f| File.mtime(f[:path]) }.reverse
      when "size"
        files.sort_by { |f| File.size(f[:path]) }
      when "size_desc"
        files.sort_by { |f| File.size(f[:path]) }.reverse
      else
        files
      end
    end

    def perform_rename(operation)
      original = operation[:original]
      new_path = operation[:new]

      result = {
        original: original,
        new: new_path,
        success: false,
        dry_run: @dry_run,
        error: nil
      }

      if original == new_path
        result[:success] = true
        result[:skipped] = true
        return result
      end

      if @dry_run
        result[:success] = true
        result[:dry_run] = true
        puts "[DRY-RUN] Would rename: '#{original}' -> '#{new_path}'" if @verbose
        return result
      end

      begin
        FileUtils.mv(original, new_path)
        result[:success] = true
        puts "Renamed: '#{original}' -> '#{new_path}'" if @verbose
      rescue => e
        result[:success] = false
        result[:error] = e.message
        puts "Error renaming '#{original}': #{e.message}" if @verbose
      end

      result
    end
  end

  class ConflictError < StandardError; end
end

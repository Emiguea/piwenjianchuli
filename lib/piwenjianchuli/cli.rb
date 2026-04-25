# frozen_string_literal: true

require "thor"
require_relative "renamer"
require_relative "strategies"

module Piwenjianchuli
  class CLI < Thor
    package_name "piwenjianchuli"
    map %w[--version -v] => :version
    map %w[--help -h] => :help

    desc "version", "Show version number"
    def version
      puts "piwenjianchuli #{Piwenjianchuli::VERSION}"
    end

    class_option :dry_run, type: :boolean, aliases: "-n", desc: "Dry run - show what would happen without making changes"
    class_option :verbose, type: :boolean, aliases: "-V", desc: "Verbose output"
    class_option :recursive, type: :boolean, aliases: "-r", desc: "Recursively process subdirectories"
    class_option :include, type: :array, aliases: "-i", desc: "Include files matching pattern (e.g., '*.jpg')"
    class_option :exclude, type: :array, aliases: "-e", desc: "Exclude files matching pattern"
    class_option :sort, type: :string, aliases: "-s", default: "name", desc: "Sort order: name, name_desc, time, time_desc, size, size_desc"

    desc "regex PATTERN [REPLACEMENT] FILES...", "Rename files using regular expression"
    method_option :ignore_case, type: :boolean, aliases: "-I", desc: "Case insensitive match"
    method_option :multiline, type: :boolean, aliases: "-M", desc: "Multiline mode"
    def regex(pattern, replacement = "", *files)
      flags = []
      flags << "i" if options[:ignore_case]
      flags << "m" if options[:multiline]

      strategy = Strategies::RegexReplace.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          pattern: pattern,
          replacement: replacement,
          flags: flags,
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "sequence FILES...", "Rename files with sequential numbers"
    method_option :start, type: :numeric, aliases: "-S", default: 1, desc: "Starting number (default: 1)"
    method_option :padding, type: :numeric, aliases: "-P", default: 3, desc: "Number padding (default: 3)"
    method_option :position, type: :string, aliases: "-p", default: "prefix", desc: "Position: prefix, suffix, replace"
    method_option :separator, type: :string, aliases: "-s", default: "_", desc: "Separator between number and name"
    def sequence(*files)
      strategy = Strategies::SequenceNumber.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          start: options[:start].to_i,
          padding: options[:padding].to_i,
          position: options[:position],
          separator: options[:separator],
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "case MODE FILES...", "Convert file name case"
    long_desc <<-DESC
Convert file names to different cases:
  lower   - Convert to lowercase
  upper   - Convert to UPPERCASE
  title   - Convert to Title Case
  camel   - Convert to camelCase
DESC
    def case(mode, *files)
      valid_modes = %w[lower upper title camel]
      unless valid_modes.include?(mode.downcase)
        puts "ERROR: Invalid mode. Valid modes: #{valid_modes.join(', ')}"
        exit 1
      end

      strategy = Strategies::CaseConversion.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          mode: mode.downcase,
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "date FILES...", "Rename files based on date"
    method_option :format, type: :string, aliases: "-f", default: "%Y%m%d", desc: "Date format (strftime style)"
    method_option :position, type: :string, aliases: "-p", default: "prefix", desc: "Position: prefix, suffix, replace"
    method_option :separator, type: :string, aliases: "-s", default: "_", desc: "Separator between date and name"
    method_option :time_source, type: :string, aliases: "-t", default: "mtime", desc: "Time source: mtime (modified), ctime (created), atime (accessed)"
    def date(*files)
      strategy = Strategies::DateBased.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          format: options[:format],
          position: options[:position],
          separator: options[:separator],
          time_source: options[:time_source],
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "replace SEARCH [REPLACE] FILES...", "Replace text in file names"
    method_option :ignore_case, type: :boolean, aliases: "-I", desc: "Case insensitive replacement"
    def replace(search, replace = "", *files)
      strategy = Strategies::ReplaceText.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          search: search,
          replace: replace,
          case_sensitive: !options[:ignore_case],
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "trim FILES...", "Trim whitespace and characters from file names"
    method_option :mode, type: :string, aliases: "-m", default: "both", desc: "Trim mode: both, leading, trailing"
    method_option :chars, type: :string, aliases: "-c", default: " \t\r\n_", desc: "Characters to trim"
    def trim(*files)
      strategy = Strategies::Trim.new
      renamer = Renamer.new(dry_run: options[:dry_run], verbose: options[:verbose])

      begin
        results = renamer.rename_files(
          strategy,
          files,
          mode: options[:mode],
          chars: options[:chars],
          recursive: options[:recursive],
          include: options[:include],
          exclude: options[:exclude],
          sort: options[:sort]
        )

        print_results(results, options[:dry_run])
      rescue ConflictError => e
        puts "ERROR: #{e.message}"
        exit 1
      end
    end

    desc "preview COMMAND [OPTIONS] FILES...", "Preview a rename operation (alias for --dry-run)"
    def preview(command, *args)
      # This is just a convenience method that adds --dry-run
      ARGV.delete_at(ARGV.index("preview") + 1) if ARGV.include?("preview")
      ARGV.unshift("--dry-run")
      start
    end

    private

    def print_results(results, dry_run)
      return if results.empty?

      success_count = results.count { |r| r[:success] }
      skipped_count = results.count { |r| r[:skipped] }
      error_count = results.count { |r| !r[:success] && !r[:skipped] }

      puts "\n--- Results ---"
      if dry_run
        puts "Dry run complete. No changes were made."
        puts "Files that would be renamed: #{success_count - skipped_count}"
        puts "Files that would be skipped (no change): #{skipped_count}"
      else
        puts "Files successfully renamed: #{success_count - skipped_count}"
        puts "Files skipped (no change needed): #{skipped_count}"
        puts "Errors: #{error_count}" if error_count > 0
      end

      if results.size <= 20 || options[:verbose]
        puts "\n--- Details ---"
        results.each do |result|
          if result[:skipped]
            puts "  [SKIPPED] '#{result[:original]}' -> '#{result[:new]}'"
          elsif result[:success]
            if result[:dry_run]
              puts "  [WOULD RENAME] '#{result[:original]}' -> '#{result[:new]}'"
            else
              puts "  [RENAME] '#{result[:original]}' -> '#{result[:new]}'"
            end
          else
            puts "  [ERROR] '#{result[:original]}': #{result[:error]}"
          end
        end
      end

      puts ""
    end
  end
end

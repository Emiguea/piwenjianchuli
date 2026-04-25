# frozen_string_literal: true

require "pathname"

module Piwenjianchuli
  module Strategies
    class Base
      def apply(file_info, _options = {})
        raise NotImplementedError, "Subclasses must implement the apply method"
      end

      protected

      def separate_filename(file_info)
        path = Pathname.new(file_info[:path])
        {
          dirname: path.dirname,
          basename: path.basename.to_s,
          extname: path.extname,
          basename_without_ext: path.basename(".*").to_s
        }
      end
    end

    class RegexReplace < Base
      def apply(file_info, options = {})
        pattern = options[:pattern]
        replacement = options[:replacement] || ""
        flags = options[:flags] || []

        parts = separate_filename(file_info)
        new_basename = apply_regex(parts[:basename_without_ext], pattern, replacement, flags)

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname],
          dirname: parts[:dirname]
        }
      end

      private

      def apply_regex(string, pattern, replacement, flags)
        regex_flags = 0
        flags.each do |flag|
          case flag
          when "i" then regex_flags |= Regexp::IGNORECASE
          when "m" then regex_flags |= Regexp::MULTILINE
          end
        end

        regex = Regexp.new(pattern, regex_flags)
        string.gsub(regex, replacement)
      end
    end

    class SequenceNumber < Base
      def apply(file_info, options = {})
        start = options[:start] || 1
        padding = options[:padding] || 3
        position = options[:position] || "prefix"
        separator = options[:separator] || "_"
        index = options[:index] || 0

        parts = separate_filename(file_info)
        sequence_number = format_number(start + index, padding)

        new_basename = build_basename(parts[:basename_without_ext], sequence_number, position, separator)

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname],
          dirname: parts[:dirname],
          index: index
        }
      end

      private

      def format_number(number, padding)
        sprintf("%0#{padding}d", number)
      end

      def build_basename(original_basename, sequence_number, position, separator)
        case position
        when "prefix"
          "#{sequence_number}#{separator}#{original_basename}"
        when "suffix"
          "#{original_basename}#{separator}#{sequence_number}"
        when "replace"
          sequence_number
        else
          "#{sequence_number}#{separator}#{original_basename}"
        end
      end
    end

    class CaseConversion < Base
      def apply(file_info, options = {})
        mode = options[:mode] || "lower"

        parts = separate_filename(file_info)
        new_basename = convert_case(parts[:basename_without_ext], mode)

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname].downcase,
          dirname: parts[:dirname]
        }
      end

      private

      def convert_case(string, mode)
        case mode
        when "lower"
          string.downcase
        when "upper"
          string.upcase
        when "title"
          string.split(/([_\s-]+)/).map { |part| part.capitalize }.join
        when "camel"
          string.split(/[_\s-]+/).map.with_index { |part, i| i == 0 ? part.downcase : part.capitalize }.join
        else
          string.downcase
        end
      end
    end

    class DateBased < Base
      def apply(file_info, options = {})
        format = options[:format] || "%Y%m%d"
        position = options[:position] || "prefix"
        separator = options[:separator] || "_"

        file_time = get_file_time(file_info[:path], options[:time_source] || "mtime")
        date_string = file_time.strftime(format)

        parts = separate_filename(file_info)
        new_basename = build_basename(parts[:basename_without_ext], date_string, position, separator)

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname],
          dirname: parts[:dirname]
        }
      end

      private

      def get_file_time(path, time_source)
        pathname = Pathname.new(path)
        case time_source
        when "mtime"
          pathname.mtime
        when "ctime"
          pathname.ctime
        when "atime"
          pathname.atime
        else
          pathname.mtime
        end
      end

      def build_basename(original_basename, date_string, position, separator)
        case position
        when "prefix"
          "#{date_string}#{separator}#{original_basename}"
        when "suffix"
          "#{original_basename}#{separator}#{date_string}"
        when "replace"
          date_string
        else
          "#{date_string}#{separator}#{original_basename}"
        end
      end
    end

    class Trim < Base
      def apply(file_info, options = {})
        mode = options[:mode] || "both"
        chars = options[:chars] || " \t\r\n_"

        parts = separate_filename(file_info)
        new_basename = trim_string(parts[:basename_without_ext], mode, chars)

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname],
          dirname: parts[:dirname]
        }
      end

      private

      def trim_string(string, mode, chars)
        char_array = chars.chars.uniq
        return string if char_array.empty?

        trimmed = string.dup

        case mode
        when "both"
          trimmed = trim_leading_chars(trimmed, char_array)
          trimmed = trim_trailing_chars(trimmed, char_array)
        when "leading"
          trimmed = trim_leading_chars(trimmed, char_array)
        when "trailing"
          trimmed = trim_trailing_chars(trimmed, char_array)
        else
          trimmed = trim_leading_chars(trimmed, char_array)
          trimmed = trim_trailing_chars(trimmed, char_array)
        end

        trimmed
      end

      def trim_leading_chars(string, char_array)
        return string if string.empty?

        index = 0
        while index < string.length && char_array.include?(string[index])
          index += 1
        end

        index > 0 ? string[index..-1] : string
      end

      def trim_trailing_chars(string, char_array)
        return string if string.empty?

        index = string.length - 1
        while index >= 0 && char_array.include?(string[index])
          index -= 1
        end

        index < string.length - 1 ? string[0..index] : string
      end
    end

    class ReplaceText < Base
      def apply(file_info, options = {})
        search = options[:search]
        replace = options[:replace] || ""
        case_sensitive = options[:case_sensitive].nil? ? true : options[:case_sensitive]

        parts = separate_filename(file_info)
        new_basename = if case_sensitive
                        parts[:basename_without_ext].gsub(search, replace)
                      else
                        parts[:basename_without_ext].gsub(/#{Regexp.escape(search)}/i, replace)
                      end

        {
          original: file_info[:path],
          new_name: new_basename + parts[:extname],
          dirname: parts[:dirname]
        }
      end
    end

    class StrategyChain
      def initialize(strategies = [])
        @strategies = strategies.dup.freeze
      end

      def add(strategy)
        @strategies = @strategies.dup << strategy
        @strategies.freeze
      end

      def apply(file_info, options = {})
        return deep_dup(file_info) if @strategies.empty?

        original_path = file_info[:original] || file_info[:path]
        current_path = file_info[:path]

        @strategies.each do |strategy|
          current_file_info = {
            path: current_path,
            original: original_path
          }

          result = strategy.apply(current_file_info, options)
          current_path = File.join(result[:dirname].to_s, result[:new_name])
        end

        {
          path: current_path,
          original: original_path
        }
      end

      private

      def deep_dup(obj)
        case obj
        when Hash
          obj.transform_values { |v| deep_dup(v) }
        when Array
          obj.map { |v| deep_dup(v) }
        when String, Numeric, Symbol, TrueClass, FalseClass, NilClass
          obj.dup rescue obj
        else
          obj.dup
        end
      end
    end
  end
end

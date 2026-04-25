# frozen_string_literal: true

RSpec.describe Piwenjianchuli::Strategies do
  let(:test_file_info) do
    {
      path: "/path/to/test_file.txt",
      original: "/path/to/test_file.txt"
    }
  end

  describe Piwenjianchuli::Strategies::RegexReplace do
    let(:strategy) { described_class.new }

    it "replaces text using regex" do
      result = strategy.apply(test_file_info, pattern: "test", replacement: "hello")

      expect(result[:new_name]).to eq("hello_file.txt")
      expect(result[:original]).to eq(test_file_info[:path])
    end

    it "supports case insensitive matching" do
      result = strategy.apply(
        test_file_info,
        pattern: "TEST",
        replacement: "hello",
        flags: ["i"]
      )

      expect(result[:new_name]).to eq("hello_file.txt")
    end

    it "leaves extension untouched" do
      file_info = { path: "/path/to/image.PNG", original: "/path/to/image.PNG" }
      result = strategy.apply(file_info, pattern: "image", replacement: "photo")

      expect(result[:new_name]).to eq("photo.PNG")
    end
  end

  describe Piwenjianchuli::Strategies::SequenceNumber do
    let(:strategy) { described_class.new }

    it "adds sequence number as prefix by default" do
      result = strategy.apply(
        test_file_info,
        start: 1,
        padding: 3,
        position: "prefix",
        index: 0
      )

      expect(result[:new_name]).to eq("001_test_file.txt")
    end

    it "adds sequence number as suffix when specified" do
      result = strategy.apply(
        test_file_info,
        start: 1,
        padding: 3,
        position: "suffix",
        index: 0
      )

      expect(result[:new_name]).to eq("test_file_001.txt")
    end

    it "respects custom padding" do
      result = strategy.apply(
        test_file_info,
        start: 5,
        padding: 5,
        position: "prefix",
        index: 0
      )

      expect(result[:new_name]).to eq("00005_test_file.txt")
    end

    it "calculates correct index" do
      result = strategy.apply(
        test_file_info,
        start: 10,
        padding: 2,
        position: "prefix",
        index: 5
      )

      expect(result[:new_name]).to eq("15_test_file.txt")
    end
  end

  describe Piwenjianchuli::Strategies::CaseConversion do
    let(:strategy) { described_class.new }

    it "converts to lowercase" do
      file_info = { path: "/path/to/TEST_FILE.TXT", original: "/path/to/TEST_FILE.TXT" }
      result = strategy.apply(file_info, mode: "lower")

      expect(result[:new_name]).to eq("test_file.txt")
    end

    it "converts to uppercase" do
      result = strategy.apply(test_file_info, mode: "upper")

      expect(result[:new_name]).to eq("TEST_FILE.txt")
    end

    it "converts to title case" do
      file_info = { path: "/path/to/test_file_name.txt", original: "/path/to/test_file_name.txt" }
      result = strategy.apply(file_info, mode: "title")

      expect(result[:new_name]).to eq("Test_File_Name.txt")
    end

    it "converts to camel case" do
      file_info = { path: "/path/to/test_file_name.txt", original: "/path/to/test_file_name.txt" }
      result = strategy.apply(file_info, mode: "camel")

      expect(result[:new_name]).to eq("testFileName.txt")
    end
  end

  describe Piwenjianchuli::Strategies::DateBased do
    let(:strategy) { described_class.new }
    let(:test_dir) { File.expand_path("../test_files", __dir__) }

    before do
      FileUtils.rm_rf(test_dir) if File.exist?(test_dir)
      FileUtils.mkdir_p(test_dir)
    end

    after do
      FileUtils.rm_rf(test_dir) if File.exist?(test_dir)
    end

    it "adds date as prefix" do
      test_file = File.join(test_dir, "test.txt")
      FileUtils.touch(test_file)
      file_mtime = File.mtime(test_file)

      file_info = { path: test_file, original: test_file }
      result = strategy.apply(
        file_info,
        format: "%Y%m%d",
        position: "prefix",
        separator: "_"
      )

      expected_date = file_mtime.strftime("%Y%m%d")
      expect(result[:new_name]).to eq("#{expected_date}_test.txt")
    end

    it "uses custom date format" do
      test_file = File.join(test_dir, "test.txt")
      FileUtils.touch(test_file)
      file_mtime = File.mtime(test_file)

      file_info = { path: test_file, original: test_file }
      result = strategy.apply(
        file_info,
        format: "%Y-%m-%d",
        position: "prefix",
        separator: "-"
      )

      expected_date = file_mtime.strftime("%Y-%m-%d")
      expect(result[:new_name]).to eq("#{expected_date}-test.txt")
    end
  end

  describe Piwenjianchuli::Strategies::Trim do
    let(:strategy) { described_class.new }

    it "trims from both ends by default" do
      file_info = { path: "/path/to/__test_file__.txt", original: "/path/to/__test_file__.txt" }
      result = strategy.apply(file_info, mode: "both", chars: " _")

      expect(result[:new_name]).to eq("test_file.txt")
    end

    it "trims only leading" do
      file_info = { path: "/path/to/__test_file__.txt", original: "/path/to/__test_file__.txt" }
      result = strategy.apply(file_info, mode: "leading", chars: " _")

      expect(result[:new_name]).to eq("test_file__.txt")
    end

    it "trims only trailing" do
      file_info = { path: "/path/to/__test_file__.txt", original: "/path/to/__test_file__.txt" }
      result = strategy.apply(file_info, mode: "trailing", chars: " _")

      expect(result[:new_name]).to eq("__test_file.txt")
    end

    describe "security: prevents regex injection" do
      it "handles ']' character safely without breaking regex" do
        file_info = { path: "/path/to/]]test_file[[.txt", original: "/path/to/]]test_file[[.txt" }
        result = strategy.apply(file_info, mode: "both", chars: "][")

        expect(result[:new_name]).to eq("test_file.txt")
      end

      it "handles '^' character safely" do
        file_info = { path: "/path/to/^^test_file^^.txt", original: "/path/to/^^test_file^^.txt" }
        result = strategy.apply(file_info, mode: "both", chars: "^")

        expect(result[:new_name]).to eq("test_file.txt")
      end

      it "handles '-' character safely" do
        file_info = { path: "/path/to/--test_file--.txt", original: "/path/to/--test_file--.txt" }
        result = strategy.apply(file_info, mode: "both", chars: "-")

        expect(result[:new_name]).to eq("test_file.txt")
      end

      it "handles regex special characters safely" do
        special_chars = ".*+?()[]{}\\^$|-"
        file_info = { path: "/path/to/#{special_chars}test#{special_chars}.txt", original: "/path/to/#{special_chars}test#{special_chars}.txt" }
        result = strategy.apply(file_info, mode: "both", chars: special_chars)

        expect(result[:new_name]).to eq("test.txt")
      end

      it "handles mixed special characters" do
        file_info = { path: "/path/to/[]^$-test_file-[$^][.txt", original: "/path/to/[]^$-test_file-[$^][.txt" }
        result = strategy.apply(file_info, mode: "both", chars: "[]^$-")

        expect(result[:new_name]).to eq("test_file.txt")
      end
    end
  end

  describe Piwenjianchuli::Strategies::StrategyChain do
    let(:trim_strategy) { Piwenjianchuli::Strategies::Trim.new }
    let(:case_strategy) { Piwenjianchuli::Strategies::CaseConversion.new }
    let(:regex_strategy) { Piwenjianchuli::Strategies::RegexReplace.new }

    describe "security: prevents state pollution" do
      it "does not modify original file_info hash" do
        original_info = {
          path: "/path/to/  TEST_FILE  .txt",
          original: "/path/to/  TEST_FILE  .txt"
        }
        original_dup = original_info.dup

        chain = described_class.new([trim_strategy, case_strategy])
        chain.apply(original_info, mode: "lower", chars: " ")

        expect(original_info).to eq(original_dup)
      end

      it "does not modify nested hash structures in original" do
        nested_hash = { nested: { key: "value" } }
        original_info = {
          path: "/path/to/test.txt",
          original: "/path/to/test.txt",
          metadata: nested_hash
        }

        chain = described_class.new([regex_strategy])
        chain.apply(original_info, pattern: "test", replacement: "hello")

        expect(original_info[:metadata][:nested][:key]).to eq("value")
      end
    end

    describe "data structure consistency" do
      it "returns consistent hash structure with :path and :original keys" do
        file_info = {
          path: "/path/to/  TEST_FILE  .txt",
          original: "/path/to/  TEST_FILE  .txt",
          extra_key: "should_not_appear"
        }

        chain = described_class.new([trim_strategy, case_strategy])
        result = chain.apply(file_info, mode: "lower", chars: " ")

        expect(result.keys).to contain_exactly(:path, :original)
        expect(result[:path]).to include("test_file.txt")
        expect(result[:original]).to eq("/path/to/  TEST_FILE  .txt")
      end

      it "preserves original path through multiple transformations" do
        original_path = "/path/to/__TEST_FILE__.txt"
        file_info = {
          path: original_path,
          original: original_path
        }

        chain = described_class.new([
          trim_strategy,
          case_strategy,
          regex_strategy
        ])

        result = chain.apply(
          file_info,
          mode: "lower",
          chars: "_",
          pattern: "test",
          replacement: "hello"
        )

        expect(result[:original]).to eq(original_path)
        expect(result[:path]).to include("hello_file.txt")
      end

      it "handles empty strategy list" do
        file_info = {
          path: "/path/to/test.txt",
          original: "/path/to/test.txt"
        }

        chain = described_class.new([])
        result = chain.apply(file_info)

        expect(result[:path]).to eq(file_info[:path])
        expect(result[:original]).to eq(file_info[:original])
      end
    end

    describe "strategy chaining" do
      it "applies strategies in order" do
        file_info = {
          path: "/path/to/  __TEST_FILE__  .txt",
          original: "/path/to/  __TEST_FILE__  .txt"
        }

        chain = described_class.new([
          trim_strategy,
          case_strategy
        ])

        result = chain.apply(
          file_info,
          mode: "lower",
          chars: " _"
        )

        expect(result[:path]).to include("test_file.txt")
      end

      it "supports adding strategies after initialization" do
        file_info = {
          path: "/path/to/__TEST_FILE__.txt",
          original: "/path/to/__TEST_FILE__.txt"
        }

        chain = described_class.new([trim_strategy])
        chain.add(case_strategy)

        result = chain.apply(
          file_info,
          mode: "lower",
          chars: "_"
        )

        expect(result[:path]).to include("test_file.txt")
      end

      it "freezes strategies to prevent external modification" do
        strategies = [trim_strategy]
        chain = described_class.new(strategies)

        expect { strategies << case_strategy }.not_to change { chain.apply(test_file_info) }
      end
    end
  end

  describe Piwenjianchuli::Strategies::ReplaceText do
    let(:strategy) { described_class.new }

    it "replaces literal text" do
      result = strategy.apply(
        test_file_info,
        search: "test",
        replace: "hello"
      )

      expect(result[:new_name]).to eq("hello_file.txt")
    end

    it "supports case insensitive replacement" do
      file_info = { path: "/path/to/TEST_file.txt", original: "/path/to/TEST_file.txt" }
      result = strategy.apply(
        file_info,
        search: "test",
        replace: "hello",
        case_sensitive: false
      )

      expect(result[:new_name]).to eq("hello_file.txt")
    end

    it "is case sensitive by default" do
      file_info = { path: "/path/to/TEST_file.txt", original: "/path/to/TEST_file.txt" }
      result = strategy.apply(
        file_info,
        search: "test",
        replace: "hello",
        case_sensitive: true
      )

      expect(result[:new_name]).to eq("TEST_file.txt")
    end
  end
end

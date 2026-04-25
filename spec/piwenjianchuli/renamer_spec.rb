# frozen_string_literal: true

RSpec.describe Piwenjianchuli::Renamer do
  let(:test_dir) { File.expand_path("../test_files", __dir__) }

  before do
    FileUtils.rm_rf(test_dir) if File.exist?(test_dir)
    FileUtils.mkdir_p(test_dir)
  end

  after do
    FileUtils.rm_rf(test_dir) if File.exist?(test_dir)
  end

  describe "#collect_files" do
    it "collects files from a directory" do
      file1 = File.join(test_dir, "file1.txt")
      file2 = File.join(test_dir, "file2.txt")
      FileUtils.touch([file1, file2])

      renamer = Piwenjianchuli::Renamer.new
      files = renamer.collect_files([test_dir])

      expect(files.size).to eq(2)
      expect(files.map { |f| f[:path] }).to include(file1, file2)
    end

    it "collects single file path" do
      file = File.join(test_dir, "test.txt")
      FileUtils.touch(file)

      renamer = Piwenjianchuli::Renamer.new
      files = renamer.collect_files([file])

      expect(files.size).to eq(1)
      expect(files.first[:path]).to eq(file)
    end

    it "respects include patterns" do
      FileUtils.touch([
        File.join(test_dir, "file1.txt"),
        File.join(test_dir, "file2.jpg"),
        File.join(test_dir, "file3.png")
      ])

      renamer = Piwenjianchuli::Renamer.new
      files = renamer.collect_files([test_dir], include: ["*.jpg", "*.png"])

      expect(files.size).to eq(2)
      file_names = files.map { |f| File.basename(f[:path]) }
      expect(file_names).to include("file2.jpg", "file3.png")
      expect(file_names).not_to include("file1.txt")
    end

    it "respects exclude patterns" do
      FileUtils.touch([
        File.join(test_dir, "file1.txt"),
        File.join(test_dir, "file2.jpg"),
        File.join(test_dir, "file3.png")
      ])

      renamer = Piwenjianchuli::Renamer.new
      files = renamer.collect_files([test_dir], exclude: ["*.jpg"])

      expect(files.size).to eq(2)
      file_names = files.map { |f| File.basename(f[:path]) }
      expect(file_names).to include("file1.txt", "file3.png")
      expect(file_names).not_to include("file2.jpg")
    end
  end

  describe "#detect_conflicts" do
    it "detects when multiple files would have same new name" do
      renamer = Piwenjianchuli::Renamer.new

      operations = [
        {
          original: "file1.txt",
          new: "result.txt",
          original_pathname: Pathname.new("file1.txt"),
          new_pathname: Pathname.new("result.txt")
        },
        {
          original: "file2.txt",
          new: "result.txt",
          original_pathname: Pathname.new("file2.txt"),
          new_pathname: Pathname.new("result.txt")
        }
      ]

      renamer.detect_conflicts(operations)
      expect(renamer.conflicts).not_to be_empty
    end

    it "detects when target file already exists" do
      existing_file = File.join(test_dir, "existing.txt")
      FileUtils.touch(existing_file)

      renamer = Piwenjianchuli::Renamer.new

      operations = [
        {
          original: File.join(test_dir, "source.txt"),
          new: existing_file,
          original_pathname: Pathname.new(File.join(test_dir, "source.txt")),
          new_pathname: Pathname.new(existing_file)
        }
      ]

      renamer.detect_conflicts(operations)
      expect(renamer.conflicts).not_to be_empty
    end
  end

  describe "#dry_run" do
    it "does not actually rename files when dry_run is true" do
      original_file = File.join(test_dir, "original.txt")
      FileUtils.touch(original_file)

      strategy = double("Strategy")
      allow(strategy).to receive(:apply).and_return({
        original: original_file,
        new_name: "renamed.txt",
        dirname: Pathname.new(test_dir)
      })

      renamer = Piwenjianchuli::Renamer.new(dry_run: true)

      expect do
        renamer.rename_files(strategy, [original_file])
      end.not_to change { File.exist?(original_file) }

      expect(File.exist?("renamed.txt")).to be false
    end
  end
end

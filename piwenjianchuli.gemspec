# frozen_string_literal: true

require_relative "lib/piwenjianchuli/version"

Gem::Specification.new do |spec|
  spec.name          = "piwenjianchuli"
  spec.version       = Piwenjianchuli::VERSION
  spec.authors       = ["Emiguea"]
  spec.email         = ["your.email@example.com"]

  spec.summary       = "A powerful batch file renaming tool with Thor CLI"
  spec.description   = "Based on Ruby, uses Thor for CLI, Pathname for cross-platform path handling. Supports regex replacement, sequence padding, case conversion, and more with dry-run preview and conflict detection."
  spec.homepage      = "https://github.com/yourusername/piwenjianchuli"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["allowed_push_host"] = "TODO: Set to your gem server 'https://example.com'"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|travis|circleci)|appveyor)})
    end
  end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "thor", "~> 1.2"
  spec.add_development_dependency "bundler", "~> 2.0"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
end

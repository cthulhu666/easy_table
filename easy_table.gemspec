require File.expand_path("../lib/easy_table/version", __FILE__)

Gem::Specification.new do |gem|
  gem.authors = ["Jakub Głuszecki"]
  gem.email = ["jakub.gluszecki@gmail.com"]
  gem.description = "A Rails view helper, table_for, that builds an HTML table from a collection " \
    "and a small DSL of columns and spans. Header colspan and rowspan follow from the structure."
  gem.summary = "HTML tables for Rails views from a collection and a column DSL"
  gem.homepage = "https://github.com/cthulhu666/easy_table"
  gem.license = "MIT"
  gem.required_ruby_version = ">= 3.2"
  gem.metadata = {"rubygems_mfa_required" => "true"}

  gem.files = Dir["lib/**/*.rb", "README.md", "LICENSE", "CHANGELOG.md"]
  gem.name = "easy_table"
  gem.require_paths = ["lib"]
  gem.version = EasyTable::VERSION

  gem.add_dependency "actionview", ">= 7.2", "< 9"
  gem.add_dependency "activesupport", ">= 7.2", "< 9"

  # `ActionView::TestCase` needs `action_controller`.
  gem.add_development_dependency "actionpack", ">= 7.2", "< 9"
  gem.add_development_dependency "appraisal", "~> 2.5"
  gem.add_development_dependency "haml", "~> 7.0"
  gem.add_development_dependency "minitest", "~> 6.0"
  gem.add_development_dependency "rake", "~> 13.0"
  # standard minor releases add cops, so bumps are deliberate.
  gem.add_development_dependency "standard", "~> 1.57.0"
end

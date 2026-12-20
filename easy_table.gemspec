# -*- encoding: utf-8 -*-
require File.expand_path('../lib/easy_table/version', __FILE__)

Gem::Specification.new do |gem|
  gem.authors       = ["Jakub Głuszecki"]
  gem.email         = ["jakub.gluszecki@gmail.com"]
  gem.description   = "HTML tables made easy (in Rails 4 & 5)"
  gem.summary       = "HTML tables made easy (in Rails 4 & 5)"
  gem.homepage      = "https://github.com/cthulhu666/easy_table"
  gem.required_ruby_version = ">= 3.2"

  gem.files         = `git ls-files`.split($\)
  gem.executables   = gem.files.grep(%r{^bin/}).map{ |f| File.basename(f) }
  gem.test_files    = gem.files.grep(%r{^(test|spec|features)/})
  gem.name          = "easy_table"
  gem.require_paths = ["lib"]
  gem.version       = EasyTable::VERSION

  gem.add_dependency 'actionview', '>= 7.2'
  gem.add_dependency 'activesupport', '>= 7.2'
  gem.add_dependency 'rubytree', '>= 1.0', '< 3'

  # `ActionView::TestCase` needs `action_controller`.
  gem.add_development_dependency 'actionpack', '>= 7.2'
  gem.add_development_dependency 'appraisal'
  gem.add_development_dependency 'minitest'
  gem.add_development_dependency 'rake'
  gem.add_development_dependency 'standard'
end

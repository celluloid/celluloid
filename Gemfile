source "https://rubygems.org"

gemspec

group :development do
  gem "pry"
end

group :test do
  gem "benchmark-ips",           require: false
  gem "rspec",       "~> 3",     require: false
  gem "rspec-retry", "~> 0.5",   require: false
  gem "rubocop", "= 0.58.2", require: false
  gem "simplecov",   "~> 0.22", require: false
end

group :development, :test do
  gem "rake"
end

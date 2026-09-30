# frozen_string_literal: true

# Runs every Ruby test file: `bundle exec ruby test/run_all.rb`
Dir[File.join(__dir__, "*_test.rb")].sort.each { |file| require file }

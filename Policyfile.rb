# frozen_string_literal: true

name 'haproxy'

default_source :supermarket

run_list 'test::default'

cookbook 'haproxy', path: '.'
cookbook 'test', path: './test/cookbooks/test'
cookbook 'yum-epel', '6.0.0'

Dir.children('./test/cookbooks/test/recipes').grep(/\.rb\z/).sort.each do |recipe|
  recipe_name = File.basename(recipe, '.rb')
  named_run_list recipe_name.to_sym, "test::#{recipe_name}"
end

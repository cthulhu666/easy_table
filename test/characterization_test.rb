require 'test_helper'

# Records today's HTML output, quirks included. A change here is a change to the contract.
CharPerson = Struct.new(:id, :name, :surname, :email, :phone)

class CharacterizationTest < ActionView::TestCase
  setup do
    @people = [
      CharPerson.new(1, 'John', 'Doe', 'john.doe@gmail.com', '123456789'),
      CharPerson.new(2, 'Alice', 'Cooper', 'alice@example.com', '987654321')
    ]
  end

  teardown { I18n.backend.reload! }

  test 'README: simplest' do
    concat(table_for(@people) do |t|
      t.column :name
      t.column :surname
    end)
    assert_equal '<table><thead><tr><th>name</th><th>surname</th></tr></thead><tbody><tr id="charperson-1"><td>John</td><td>Doe</td></tr><tr id="charperson-2"><td>Alice</td><td>Cooper</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'README: simple, with class option, blocks and class lambda' do
    concat(table_for(@people, class: 'people') do |t|
      t.column(:name, class: 'name') { |person| person.name.downcase }
      t.column(:surname, class: ->(person) { ['surname', person.surname.length > 5 && 'long'].compact }) { |person| person.surname.upcase }
    end)
    assert_equal '<table class="people"><thead><tr><th>name</th><th>surname</th></tr></thead><tbody><tr id="charperson-1"><td class="name">john</td><td class="surname">DOE</td></tr><tr id="charperson-2"><td class="name">alice</td><td class="surname long">COOPER</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'README: spans' do
    concat(table_for(@people) do |t|
      t.span 'personal data' do |s|
        s.column :name
        s.column :surname
      end
      t.span 'contact data' do |s|
        s.column :email
        s.column :phone
      end
    end)
    assert_equal '<table><thead><tr><th colspan="2" scope="col">personal data</th><th colspan="2" scope="col">contact data</th></tr><tr><th>name</th><th>surname</th><th>email</th><th>phone</th></tr></thead><tbody><tr id="charperson-1"><td>John</td><td>Doe</td><td>john.doe@gmail.com</td><td>123456789</td></tr><tr id="charperson-2"><td>Alice</td><td>Cooper</td><td>alice@example.com</td><td>987654321</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'README: I18n headers keyed by controller_name.singularize' do
    assert_equal 'test', controller_name
    I18n.backend.store_translations(:en, easy_table: { test: { name: 'Name', surname: 'Surname' } })
    concat(table_for(@people) do |t|
      t.column :name
      t.column :surname
    end)
    assert_equal '<table><thead><tr><th>Name</th><th>Surname</th></tr></thead><tbody><tr id="charperson-1"><td>John</td><td>Doe</td></tr><tr id="charperson-2"><td>Alice</td><td>Cooper</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'README: explicit labels on column and span' do
    concat(table_for(@people) do |t|
      t.column :name, 'Name'
      t.span :personal, 'Personal' do |s|
        s.column :surname, 'Surname'
      end
    end)
    assert_equal '<table><thead><tr><th>Name</th><th colspan="1" scope="col">Personal</th></tr><tr><th>Surname</th></tr></thead><tbody><tr id="charperson-1"><td>John</td><td>Doe</td></tr><tr id="charperson-2"><td>Alice</td><td>Cooper</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'table_helper_test: strings with tr_class and tr_foo lambda' do
    concat(table_for(%w[foo bar buzz], class: 'easy', tr_class: 'fun', tr_foo: ->(e) { e.length > 3 }) do |t|
      t.column :downcase
      t.column(:upcase) { |e| e.upcase }
    end)
    assert_equal '<table class="easy"><thead><tr><th>downcase</th><th>upcase</th></tr></thead><tbody><tr class="fun" foo="false"><td>foo</td><td>FOO</td></tr><tr class="fun" foo="false"><td>bar</td><td>BAR</td></tr><tr class="fun" foo="true"><td>buzz</td><td>BUZZ</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'table_helper_test: records with spans, header_class, class lambda and content_tag block' do
    concat(table_for(@people) do |t|
      t.span(:names) do |s|
        s.column :name, class: 'name', header_class: 'name_head'
        s.column(:surname) { |person| content_tag(:span, person.surname.capitalize) }
      end
      t.span(:contact_data) do |s|
        s.column :email, class: ->(person) { ['foo', 'bar', person.email =~ /gmail/ && 'gmail'].compact }
        s.column :phone
      end
    end)
    assert_equal '<table><thead><tr><th colspan="2" scope="col">names</th><th colspan="2" scope="col">contact_data</th></tr><tr><th class="name_head">name</th><th>surname</th><th>email</th><th>phone</th></tr></thead><tbody><tr id="charperson-1"><td class="name">John</td><td><span>Doe</span></td><td class="foo bar gmail">john.doe@gmail.com</td><td>123456789</td></tr><tr id="charperson-2"><td class="name">Alice</td><td><span>Cooper</span></td><td class="foo bar">alice@example.com</td><td>987654321</td></tr></tbody></table>',
                 output_buffer.to_s
  end

  test 'table_helper_test: nested spans with header_rowspan on an empty collection' do
    concat(table_for([]) do |t|
      t.span :span1 do |s1|
        s1.span :span2 do |s2|
          s2.column :col1
          s2.column :col2
        end
        s1.span :span3 do |s3|
          s3.column :col3
          s3.column :col4
        end
      end
      t.span :span4 do |s4|
        s4.column :col5
        s4.column :col6
      end
      t.column :col7, header_rowspan: 3
    end)
    assert_equal '<table><thead><tr><th colspan="4" scope="col">span1</th><th colspan="2" scope="col">span4</th><th rowspan="3">col7</th></tr><tr><th colspan="2" scope="col">span2</th><th colspan="2" scope="col">span3</th><th>col5</th><th>col6</th></tr><tr><th>col1</th><th>col2</th><th>col3</th><th>col4</th></tr></thead><tbody></tbody></table>',
                 output_buffer.to_s
  end
end

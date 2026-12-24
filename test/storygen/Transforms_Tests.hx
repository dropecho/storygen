package storygen;

import utest.Assert;
import dropecho.storygen.*;

class Transforms_Tests extends utest.Test {
	public function test_capitalize() {
		var s = "hi";
		var expected = "Hi";

		var out = Transforms.get("capitalize")(s);
		Assert.equals(expected, out);
	}

	public function test_titlize() {
		var s = "lord banana of lemonville";
		var expected = "Lord Banana Of Lemonville";

		var out = Transforms.get("titlize")(s);
		Assert.equals(expected, out);
	}

	public function test_a_const() {
		var s = "bird";
		var expected = "a bird";

		var out = Transforms.get('a')(s);
		Assert.equals(expected, out);
	}

	public function test_a_const_by_name() {
		var s = "bird";
		var expected = "a bird";

		var out = Transforms.get("a")(s);
		Assert.equals(expected, out);
	}

	public function test_a_vowel() {
		var s = "owl";
		var expected = "an owl";

		var out = Transforms.get('a')(s);
		Assert.equals(expected, out);
	}

	public function test_pluralize() {
		Assert.equals("owls", Transforms.get('pluralize')("owl"));
		Assert.equals("birds", Transforms.get('pluralize')("bird"));
		Assert.equals("batches", Transforms.get('pluralize')("batch"));
		Assert.equals("glories", Transforms.get('pluralize')("glory"));
	}

	public function test_pluralize_th_ending() {
		Assert.equals("baths", Transforms.get('pluralize')("bath"));
	}

	public function test_pluralize_ey_ending() {
		Assert.equals("monkeys", Transforms.get('pluralize')("monkey"));
	}

	public function test_pluralize_empty_string() {
		Assert.equals("s", Transforms.get('pluralize')(""));
	}

	public function test_pluralize_x_ending() {
		Assert.equals("foxes", Transforms.get("pluralize")("fox"));
	}

	public function test_capitalize_empty_string() {
		Assert.equals("", Transforms.get("capitalize")(""));
	}

	public function test_toUpperCase() {
		Assert.equals("LORD BANANA", Transforms.get("toUpperCase")("Lord Banana"));
	}

	public function test_toLowerCase() {
		Assert.equals("lord banana", Transforms.get("toLowerCase")("Lord Banana"));
	}

	public function test_trim() {
		Assert.equals("lord banana", Transforms.get("trim")("  lord banana\n"));
	}

	public function test_set_registers_a_transform() {
		Transforms.set("transformsTestsDouble", text -> text + text);

		Assert.equals("hihi", Transforms.get("transformsTestsDouble")("hi"));
	}

	public function test_get_unknown_name_is_null() {
		Assert.isNull(Transforms.get("transformsTestsUnknown"));
	}
}

require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "enforces nickname presence, length, ASCII format, and case-insensitive uniqueness" do
    existing = create(:user, nickname: "SantaOne")

    duplicate = build(:user, nickname: "santaone")
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:nickname], "уже занят другим пользователем"

    cyrillic = build(:user, nickname: "ДедМороз")
    assert_not cyrillic.valid?
    assert_includes cyrillic.errors[:nickname], "может содержать только латинские буквы, цифры и знак подчеркивания"

    too_short = build(:user, nickname: "a")
    assert_not too_short.valid?

    too_long = build(:user, nickname: "a" * 31)
    assert_not too_long.valid?

    valid = build(:user, nickname: "Elf_2026")
    assert valid.valid?
    assert existing.persisted?
  end

  test "authenticates by nickname case-insensitively or by email" do
    user = create(:user, nickname: "Frosty_99", email: "frosty@example.com")

    assert_equal user, User.find_for_database_authentication(login: "frosty_99")
    assert_equal user, User.find_for_database_authentication(login: "FROSTY_99")
    assert_equal user, User.find_for_database_authentication(login: "FROSTY@EXAMPLE.COM")
  end
end

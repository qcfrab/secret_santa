require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "renders landing page with sign up and login CTAs for guests and no UI kit showcase" do
    get root_path
    assert_response :success

    assert_select ".hero"
    assert_select ".hero svg.hero-ornament", count: 2
    assert_select ".festive-divider svg"
    assert_select ".feature-pills", count: 0
    assert_select "footer.site-footer"
    assert_select ".home-landing", count: 0
    assert_select ".hero a[href=?]", new_user_registration_path, text: "Зарегистрироваться"
    assert_select ".hero a[href=?]", new_user_session_path, text: "Войти"
    assert_select ".ui-kit-showcase", count: 0
    assert_select ".events-grid", count: 0
    assert_no_match(/UI-кит/, response.body)
    assert_no_match(/Как это работает/, response.body)
  end

  test "renders landing page with event and wishlist CTAs for signed-in users" do
    sign_in create(:user)
    get root_path
    assert_response :success

    assert_select ".hero"
    assert_select ".hero svg.hero-ornament", count: 2
    assert_select ".festive-divider svg"
    assert_select ".feature-pills", count: 0
    assert_select "footer.site-footer"
    assert_select ".home-landing", count: 0
    assert_select ".hero a[href=?]", events_path, text: "Мои игры"
    assert_select ".hero a[href=?]", new_event_path, text: "+ Создать игру"
    assert_select ".hero a[href=?]", wishes_path, text: "Мой вишлист"
    assert_select ".ui-kit-showcase", count: 0
    assert_select ".events-grid", count: 0
    assert_no_match(/Как это работает/, response.body)
  end
end

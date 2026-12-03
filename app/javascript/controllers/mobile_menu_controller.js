import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "panel"]

  toggle() {
    const isOpen = this.element.classList.toggle("is-mobile-open")
    this.syncAria(isOpen)
  }

  close() {
    this.element.classList.remove("is-mobile-open")
    this.syncAria(false)
  }

  closeOnOutsideClick(event) {
    if (!this.element.contains(event.target)) {
      this.close()
    }
  }

  syncAria(isOpen) {
    if (this.hasButtonTarget) {
      this.buttonTarget.setAttribute("aria-expanded", isOpen ? "true" : "false")
    }
  }
}

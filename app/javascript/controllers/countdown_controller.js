import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
    static targets = ["days", "hours", "minutes", "seconds"]
    static values = { target: String }

    connect() {
        this.targetDate = new Date(this.targetValue).getTime()
        this.update()
        this.timer = setInterval(() => this.update(), 1000)
    }

    disconnect() {
        if (this.timer) clearInterval(this.timer)
    }

    update() {
        const now = Date.now()
        const diff = Math.max(0, this.targetDate - now)

        const days = Math.floor(diff / (1000 * 60 * 60 * 24))
        const hours = Math.floor((diff / (1000 * 60 * 60)) % 24)
        const minutes = Math.floor((diff / (1000 * 60)) % 60)
        const seconds = Math.floor((diff / 1000) % 60)

        if (this.hasDaysTarget) this.daysTarget.textContent = String(days)
        if (this.hasHoursTarget) this.hoursTarget.textContent = String(hours).padStart(2, "0")
        if (this.hasMinutesTarget) this.minutesTarget.textContent = String(minutes).padStart(2, "0")
        if (this.hasSecondsTarget) this.secondsTarget.textContent = String(seconds).padStart(2, "0")
    }
}
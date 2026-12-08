const Completer = {
  mounted() {
    this.input = this.el.querySelector("#search-input")

    this.input.addEventListener("keydown", (event) => this.keydown(event))

    // Any edit, including deleting back to an empty input, should show suggestions again even if
    // the listbox was dismissed while the input kept focus.
    this.input.addEventListener("input", () => this.reopen())

    // Pressing on options, chips, or the menu itself would otherwise pull focus out of the input,
    // so the press is ignored for focus purposes and the click still fires as usual.
    this.el.addEventListener("mousedown", (event) => {
      if (event.target === this.input) return

      event.preventDefault()

      // A press on empty space around the chips should land in the input, like a text field.
      if (!event.target.closest("button, a")) this.input.focus()
    })

    // Focus leaving the form closes the menu, whether by Tab, a click elsewhere, or an extension
    // like Vimium that swallows Escape and blurs the input itself. Switching windows doesn't
    // count, so the menu is still open on return.
    this.el.addEventListener("focusout", () => {
      setTimeout(() => {
        if (document.hasFocus() && !this.el.contains(document.activeElement)) this.close()
      }, 0)
    })

    this.handleEvent("completed", ({ buffer }) => {
      this.input.value = buffer
      this.input.setSelectionRange(buffer.length, buffer.length)
    })
  },

  // Suggestions re-render whenever the buffer changes, so any active option is stale.
  updated() {
    this.activate(null)
  },

  options() {
    return Array.from(this.el.querySelectorAll("#search-options [role=option]"))
  },

  activate(option) {
    for (const node of this.options()) {
      node.setAttribute("aria-selected", node === option ? "true" : "false")
    }

    if (option) {
      this.input.setAttribute("aria-activedescendant", option.id)
      option.scrollIntoView({ block: "nearest" })
    } else {
      this.input.removeAttribute("aria-activedescendant")
    }
  },

  reopen() {
    const suggest = this.el.querySelector("#search-suggest")

    if (getComputedStyle(suggest).display === "none") {
      this.liveSocket.execJS(this.input, this.input.getAttribute("phx-focus"), "focus")
    }
  },

  close() {
    this.liveSocket.execJS(this.el, this.el.getAttribute("phx-click-away"), "click")
  },

  keydown(event) {
    const options = this.options()
    const active = this.el.querySelector("#search-options [aria-selected=true]")
    const index = options.indexOf(active)

    switch (event.key) {
      case "Tab":
        if (event.shiftKey || this.input.value.trim() === "" || options.length === 0) {
          this.close()
          return
        }

        event.preventDefault()
        this.pushEventTo("#search", "complete", {})
        break

      case "ArrowDown":
        if (options.length === 0) return

        event.preventDefault()
        this.reopen()
        this.activate(options[(index + 1) % options.length])
        break

      case "ArrowUp":
        if (options.length === 0) return

        event.preventDefault()
        this.reopen()
        this.activate(options[index <= 0 ? options.length - 1 : index - 1])
        break

      case "Enter":
        if (!active) return

        event.preventDefault()
        active.click()
        break

      // Deleting past the start of an empty input pulls the last chip back in for editing.
      // A held key stops there, as repeats would outrun the round trip and pull in more chips.
      case "Backspace": {
        const chips = this.el.querySelectorAll("[data-edit-filter]")
        const last = chips[chips.length - 1]

        if (event.repeat || this.input.value !== "" || !last) return

        event.preventDefault()
        this.pushEventTo("#search", "edit-filter", { param: last.dataset.editFilter })
        break
      }

      case "Escape":
        this.input.blur()
        this.close()
        break
    }
  },
}

export default Completer

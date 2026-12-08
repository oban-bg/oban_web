defmodule Oban.Web.SearchComponent do
  use Oban.Web, :live_component

  alias Oban.Web.Search

  @spinner_timeout 100

  @impl Phoenix.LiveComponent
  def mount(socket) do
    {:ok, assign(socket, buffer: "", loading: false)}
  end

  # Suggestions computed in the background are tagged with the buffer and params they were
  # computed for, and dropped when either has moved on so a slow lookup never replaces a newer one.
  @impl Phoenix.LiveComponent
  def update(%{suggest_for: suggest_for, suggestions: suggestions}, socket) do
    if suggest_for == {socket.assigns.buffer, socket.assigns.params} do
      {:ok, assign(socket, loading: false, suggestions: suggestions)}
    else
      {:ok, socket}
    end
  end

  def update(assigns, socket) do
    params_changed? = Map.get(socket.assigns, :params) != assigns.params

    socket = assign(socket, assigns)

    cond do
      not Map.has_key?(socket.assigns, :suggestions) ->
        {:ok, assign(socket, suggestions: suggest(socket, socket.assigns.buffer))}

      params_changed? ->
        {:ok, async_suggest(socket, socket.assigns.buffer)}

      true ->
        {:ok, socket}
    end
  end

  @impl Phoenix.LiveComponent
  def render(assigns) do
    ~H"""
    <form
      class="grow relative"
      id="search"
      data-shortcut={JS.focus(to: "#search-input")}
      phx-hook="Completer"
      phx-change="change"
      phx-click-away={hide_suggest()}
      phx-submit="search"
      phx-target={@myself}
    >
      <div
        id="search-wrapper"
        class="w-full flex items-center space-x-1.5 rounded-md shadow-inner ring-1 ring-inset ring-gray-300 dark:ring-gray-700"
      >
        <div class="ml-1.5 flex-none">
          <%= if @loading do %>
            <Icons.spinner class="w-5 h-5 text-gray-200 animate-spin dark:text-gray-600 fill-violet-500" />
          <% else %>
            <Icons.icon name="icon-magnifying-glass" class="w-5 h-5 text-gray-500" />
          <% end %>
        </div>

        <div class="w-full pr-8 flex flex-wrap gap-x-1.5">
          <%!-- Chips live in their own box so adding or removing one never moves the input, which
          Chrome treats as a blur that drops the focus styling. --%>
          <div id="search-filters" class="contents">
            <.filter
              :for={{param, terms} <- filterable(@params, @queryable)}
              param={param}
              terms={terms}
            />
          </div>

          <input
            aria-autocomplete="list"
            aria-controls="search-options"
            aria-describedby="search-keys"
            aria-expanded="false"
            aria-label="Add filters"
            autocomplete="off"
            autocorrect="false"
            class="min-w-[10rem] flex-grow my-2 px-0 py-0.5 text-sm appearance-none border-none bg-transparent placeholder-gray-400 dark:placeholder-gray-500 focus:ring-0"
            id="search-input"
            name="terms"
            phx-blur={hide_focus()}
            phx-click={show_focus()}
            phx-debounce={100}
            phx-focus={show_focus()}
            phx-target={@myself}
            placeholder="Add filters"
            role="combobox"
            spellcheck="false"
            type="search"
            value={@buffer}
          />
        </div>
      </div>

      <button
        aria-label="Clear filters"
        class={[
          "absolute inset-y-0 right-0 pr-3 items-center text-gray-400 hover:text-blue-500",
          "focus-visible:outline-none focus-visible:text-blue-500",
          unless(clearable?(@buffer, @params, @queryable), do: "hidden")
        ]}
        data-title="Clear filters"
        id="search-reset"
        phx-click="clear"
        phx-hook="Tippy"
        phx-target={@myself}
        type="button"
      >
        <Icons.icon name="icon-x-circle" class="w-5 h-5" />
      </button>

      <div
        class="hidden absolute z-10 mt-1 w-full text-sm shadow-lg bg-white dark:bg-gray-800 focus:outline-none overflow-hidden rounded-md ring-1 ring-black/5"
        id="search-suggest"
      >
        <div id="search-options" class="p-2" role="listbox" aria-label="Suggestions">
          <.option
            :for={{{name, desc, exmp}, index} <- Enum.with_index(@suggestions)}
            buff={@buffer}
            desc={desc}
            exmp={exmp}
            index={index}
            name={name}
          />
        </div>

        <div
          :if={Enum.empty?(@suggestions)}
          class="w-full flex items-center space-x-2 px-3 pb-2"
          role="status"
        >
          <Icons.icon name="icon-exclamation-circle" class="w-5 h-5 text-gray-400" />
          <span class="text-gray-700 dark:text-gray-300">
            No suggestions matching <b>"{@buffer}"</b>
          </span>
        </div>

        <div class="w-full flex items-center justify-between p-2 bg-gray-100 dark:bg-gray-900 text-gray-500 dark:text-gray-400">
          <a
            href="https://oban.pro/docs/web/filtering.html"
            class="flex items-center space-x-1 rounded-sm hover:text-gray-950 dark:hover:text-gray-100 focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-blue-500"
            title="Read the filtering and searching guide"
            target="_blank"
          >
            <Icons.icon name="icon-info-circle" class="w-4 h-4" />
            <span class="text-xs">Filtering Tips</span>
          </a>

          <p id="search-keys" class="flex items-center space-x-1.5 text-xs whitespace-nowrap">
            <.key_hint key="Tab">completes</.key_hint>
            <span aria-hidden="true">·</span>
            <.key_hint key="↑↓">choose</.key_hint>
            <span aria-hidden="true">·</span>
            <.key_hint key="Enter">applies</.key_hint>
            <span aria-hidden="true">·</span>
            <.key_hint key="Esc">closes</.key_hint>
          </p>
        </div>
      </div>
    </form>
    """
  end

  attr :param, :any, required: true
  attr :terms, :any, required: true

  defp filter(assigns) do
    ~H"""
    <div class="my-1.5 flex items-center text-sm font-medium" id={"search-filter-#{@param}"}>
      <button
        aria-label={"Edit filter #{Oban.Web.Search.format_filter(@param, @terms)}"}
        class="pl-1.5 pr-0.5 py-1 cursor-text text-gray-700 dark:text-violet-950 bg-violet-100 dark:bg-violet-300 hover:bg-violet-200 dark:hover:bg-violet-200 rounded-s-md whitespace-nowrap focus-visible:outline-none focus-visible:bg-violet-200"
        data-edit-filter={@param}
        type="button"
        phx-click={
          "edit-filter"
          |> JS.push(value: %{param: @param}, target: "#search")
          |> JS.focus(to: "#search-input")
        }
      >
        {Oban.Web.Search.format_filter(@param, @terms)}
      </button>

      <button
        aria-label={"Remove filter #{Oban.Web.Search.format_filter(@param, @terms)}"}
        class="flex items-center pl-0.5 pr-1 py-1 rounded-e-md text-gray-800/70 bg-violet-100 dark:bg-violet-300 hover:bg-violet-500 dark:hover:bg-violet-500 hover:text-gray-100 focus-visible:outline-none focus-visible:bg-violet-500 focus-visible:text-gray-100"
        type="button"
        phx-click="remove-filter"
        phx-value-param={@param}
        phx-value-terms={@terms}
        phx-target="#search"
      >
        <Icons.icon name="icon-x-mark" class="w-5 h-5" />
      </button>
    </div>
    """
  end

  attr :buff, :string
  attr :desc, :string
  attr :exmp, :string
  attr :index, :integer
  attr :name, :string

  defp option(assigns) do
    ~H"""
    <button
      aria-selected="false"
      class="w-full flex items-center cursor-pointer p-1 rounded-md group hover:bg-violet-500 aria-selected:bg-violet-500"
      id={"search-option-#{@index}"}
      phx-click={
        "append"
        |> JS.push(value: %{choice: @name}, target: "#search")
        |> JS.focus(to: "#search-input")
      }
      role="option"
      tabindex="-1"
      type="button"
    >
      <span class="block px-1 py-0.5 font-medium rounded-md bg-gray-100 dark:bg-gray-900">
        {highlight(@name, @buff)}
      </span>
      <span class="block ml-2 text-gray-600 dark:text-gray-300 group-hover:text-white group-aria-selected:text-white">
        {@desc}
      </span>
      <span class="block ml-auto text-right text-gray-400 dark:text-gray-500 group-hover:text-white group-aria-selected:text-white">
        {@exmp}
      </span>
    </button>
    """
  end

  attr :key, :string, required: true
  slot :inner_block, required: true

  defp key_hint(assigns) do
    ~H"""
    <span class="flex items-center space-x-1">
      <kbd class="px-1 py-px rounded-sm text-xs font-sans bg-white dark:bg-gray-800 ring-1 ring-gray-300 dark:ring-gray-700">
        {@key}
      </kbd>
      <span>{render_slot(@inner_block)}</span>
    </span>
    """
  end

  defp clearable?(buffer, params, queryable) do
    String.length(buffer) > 0 or map_size(filterable(params, queryable)) > 0
  end

  defp filterable(params, queryable), do: Map.take(params, queryable.filterable())

  defp highlight(value, substr) do
    match =
      substr
      |> String.split([":", "."], trim: true)
      |> List.last()

    if is_binary(value) and is_binary(match) do
      pattern = Regex.compile!("(#{Regex.escape(match)})", "i")

      value
      |> String.replace(pattern, "<b>\\1</b>")
      |> raw()
    else
      value
    end
  end

  def show_focus do
    %JS{}
    |> JS.remove_class("ring-gray-300 dark:ring-gray-700", to: "#search-wrapper")
    |> JS.add_class("shadow-blue-100 dark:shadow-blue-950", to: "#search-wrapper")
    |> JS.add_class("ring-blue-500 dark:ring-blue-700", to: "#search-wrapper")
    |> JS.add_class("bg-blue-100/30 dark:bg-blue-900/30", to: "#search-wrapper")
    |> JS.set_attribute({"aria-expanded", "true"}, to: "#search-input")
    |> JS.show(to: "#search-suggest")
  end

  # Closing the suggest menu is done with push events to allow clicking on a suggestion to fire
  # before the menu closes.
  def hide_focus do
    %JS{}
    |> JS.add_class("ring-gray-300 dark:ring-gray-700", to: "#search-wrapper")
    |> JS.remove_class("shadow-blue-100 dark:shadow-blue-950", to: "#search-wrapper")
    |> JS.remove_class("ring-blue-500 dark:ring-blue-700", to: "#search-wrapper")
    |> JS.remove_class("bg-blue-100/30 dark:bg-blue-900/30", to: "#search-wrapper")
  end

  defp hide_suggest do
    %JS{}
    |> JS.hide(to: "#search-suggest")
    |> JS.set_attribute({"aria-expanded", "false"}, to: "#search-input")
  end

  # Events

  @impl Phoenix.LiveComponent
  def handle_event("change", %{"terms" => buffer}, socket) do
    socket =
      socket
      |> assign(buffer: buffer)
      |> async_suggest(buffer)

    {:noreply, socket}
  end

  def handle_event("clear", _params, socket) do
    suggestions = socket.assigns.queryable.suggest("", socket.assigns.conf)

    {:noreply,
     socket
     |> assign(buffer: "", loading: false, suggestions: suggestions)
     |> push_event("completed", %{buffer: ""})
     |> push_patch(to: oban_path(socket.assigns.page), replace: true)}
  end

  def handle_event("append", %{"choice" => choice}, socket) do
    buffer = socket.assigns.queryable.append(socket.assigns.buffer, choice)

    socket
    |> assign(buffer: buffer)
    |> push_event("completed", %{buffer: buffer})
    |> handle_submit()
  end

  def handle_event("complete", _params, socket) do
    buffer = socket.assigns.queryable.complete(socket.assigns.buffer, socket.assigns.conf)

    socket =
      socket
      |> assign(buffer: buffer)
      |> push_event("completed", %{buffer: buffer})
      |> async_suggest(buffer)

    {:noreply, socket}
  end

  # The submitted value wins over the buffer because Enter can land before a debounced change.
  def handle_event("search", params, socket) do
    socket
    |> assign(buffer: Map.get(params, "terms", socket.assigns.buffer))
    |> handle_submit()
  end

  def handle_event("remove-filter", %{"param" => param, "terms" => _}, socket) do
    params = Map.delete(socket.assigns.params, String.to_existing_atom(param))

    {:noreply, push_patch(socket, to: oban_path(socket.assigns.page, params), replace: true)}
  end

  # Editing a chip removes the filter and moves its text into the input, so Enter puts it back.
  def handle_event("edit-filter", %{"param" => param}, socket) do
    key = String.to_existing_atom(param)

    case Map.fetch(socket.assigns.params, key) do
      {:ok, terms} ->
        buffer = edit_text(key, terms)
        params = Map.delete(socket.assigns.params, key)

        {:noreply,
         socket
         |> assign(buffer: buffer)
         |> push_event("completed", %{buffer: buffer})
         |> async_suggest(buffer)
         |> push_patch(to: oban_path(socket.assigns.page, params), replace: true)}

      :error ->
        {:noreply, socket}
    end
  end

  # The completed event keeps the input in sync because LiveView leaves a focused input's value
  # alone, and picking a suggestion by keyboard never moves focus out of the input.
  defp handle_submit(socket) do
    %{buffer: buffer, queryable: queryable} = socket.assigns

    if String.ends_with?(buffer, ":") or String.ends_with?(buffer, ".") do
      {:noreply, async_suggest(socket, buffer)}
    else
      parsed = queryable.parse(buffer)
      params = merge_params(socket.assigns.params, parsed)
      suggestions = queryable.suggest("", socket.assigns.conf)

      {:noreply,
       socket
       |> assign(buffer: "", loading: false, suggestions: suggestions)
       |> push_event("completed", %{buffer: ""})
       |> push_patch(to: oban_path(socket.assigns.page, params), replace: true)}
    end
  end

  # Chip text that parses back to the same filter. Only path values strip quotes when parsed,
  # so they're the only ones quoted.
  defp edit_text(key, [path, term]) when is_list(path) and is_binary(term) do
    if String.match?(term, ~r/[\s,]/) and not String.starts_with?(term, ~s(")) do
      Search.format_filter(key, [path, ~s("#{term}")])
    else
      Search.format_filter(key, [path, term])
    end
  end

  defp edit_text(key, terms), do: Search.format_filter(key, terms)

  # List values accumulate, so searching adds to filters picked elsewhere, while path values such
  # as args.id:1 and string values such as state:completed can only hold one term and are replaced.
  defp merge_params(params, parsed) do
    params
    |> Map.merge(parsed, fn
      _key, [path, _] = _old, new when is_list(path) -> new
      _key, old, [path, _] = new when is_list(old) and is_list(path) -> new
      _key, old, new when is_list(old) and is_list(new) -> Enum.uniq(old ++ new)
      _key, _old, new -> new
    end)
    |> Map.delete(:none)
  end

  defp suggest(socket, buffer) do
    socket.assigns.queryable.suggest(buffer, socket.assigns.conf,
      params: socket.assigns.params,
      resolver: socket.assigns.resolver
    )
  end

  # The task replies only through send_update, so it's ignored when it outlives the spinner delay
  # rather than leaving a reply message for whichever page hosts the component.
  defp async_suggest(socket, buffer) do
    self = self()
    id = socket.assigns.id
    suggest_for = {buffer, socket.assigns.params}

    fun = fn ->
      suggestions = suggest(socket, buffer)

      send_update(self, __MODULE__, id: id, suggest_for: suggest_for, suggestions: suggestions)
    end

    task = Task.async(fun)

    case Task.yield(task, @spinner_timeout) do
      nil ->
        Task.ignore(task)

        assign(socket, loading: true)

      _ok ->
        socket
    end
  end
end

defmodule Oban.Web.SearchTest do
  use Oban.Web.Case, async: true

  alias Oban.Web.Search

  describe "parse/2" do
    import Search, only: [parse: 2]

    @qualifiers [names: [default: true], nodes: []]

    test "sending bare terms to the default qualifier" do
      assert %{names: ["mail"]} == parse("mail", @qualifiers)
      assert %{names: ["mail"], nodes: ["web.1"]} == parse("mail nodes:web.1", @qualifiers)
    end

    test "preserving punctuation within values" do
      assert %{names: ["foo/bar"]} == parse("names:foo/bar", @qualifiers)
      assert %{names: ["a+b", "c$d"]} == parse("a+b,c$d", @qualifiers)
    end

    test "dropping bare terms without a default qualifier" do
      assert %{none: ""} == parse("mail", nodes: [])
    end
  end

  describe "preview/2" do
    import Search, only: [preview: 2]

    @qualifiers [
      args: [kind: :path],
      ids: [parse: :ints],
      names: [default: true],
      nodes: []
    ]

    test "applying complete terms, including bare terms for the default qualifier" do
      assert %{names: ["mail"]} == preview("mail", @qualifiers)
      assert %{names: ["mail"], nodes: ["web.1"]} == preview("mail nodes:web.1", @qualifiers)
      assert %{args: [["id"], "1"]} == preview("args.id:1", @qualifiers)
    end

    test "skipping terms that are still being typed" do
      assert %{} == preview("", @qualifiers)
      assert %{} == preview("nodes:", @qualifiers)
      assert %{} == preview("args.", @qualifiers)
      assert %{} == preview("args.id", @qualifiers)
      assert %{} == preview("ids:1a", @qualifiers)
      assert %{nodes: ["web.1"]} == preview("nodes:web.1,", @qualifiers)
      assert %{names: ["mail"]} == preview("mail nodes:", @qualifiers)
    end

    test "dropping bare terms without a default qualifier" do
      assert %{} == preview("mail", nodes: [])
    end
  end

  describe "suggest/4" do
    @qualifiers [
      names: [default: true, suggest: [{"mailers", "", ""}, {"media", "", ""}]],
      nodes: []
    ]

    test "suggesting default qualifier values for bare terms" do
      assert [{"names:mailers", _, _}, {"names:media", _, _}] =
               Search.suggest("m", @qualifiers, nil)

      assert [{"nodes:", _, _}] = Search.suggest("no", @qualifiers, nil)
    end
  end

  describe "append/2" do
    import Search, only: [append: 3]

    @known MapSet.new(~w(args. queues:))

    test "appending new qualifiers" do
      assert "queues:" == append("qu", "queues:", @known)
      assert "queues:" == append("queue", "queues:", @known)
      assert "queues:" == append("queue:", "queues:", @known)
      assert "args." == append("arg", "args.", @known)
    end

    test "preventing duplicate qualifier values" do
      assert "queues:" == append("queues:", "queues:", @known)
    end

    test "replacing a bare term with a qualified default value" do
      qualifiers = [names: [default: true], args: [kind: :path]]

      assert "names:mailers" == Search.append("mail", "names:mailers", qualifiers)
      assert ~s(names:"my queue") == Search.append("my", "names:my queue", qualifiers)
      assert "args." == Search.append("ar", "args.", qualifiers)

      assert "nodes:web names:mailers" ==
               Search.append("nodes:web mail", "names:mailers", qualifiers)
    end

    test "quoting terms with whitespace" do
      assert ~s(args.account:"A B C") == append("args.account:A", "A B C", @known)
      assert ~s(args.account:"A,B,C") == append("args.account:A", "A,B,C", @known)
    end
  end
end

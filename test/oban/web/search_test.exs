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

    test "quoting terms with whitespace" do
      assert ~s(args.account:"A B C") == append("args.account:A", "A B C", @known)
      assert ~s(args.account:"A,B,C") == append("args.account:A", "A,B,C", @known)
    end
  end

  describe "expand_globs/2" do
    @known ~w(MyApp.Api.Digest MyApp.Api.Sync MyApp.DigestMailer Other.Worker)

    test "replacing patterns with the known values they match" do
      expand = &Search.expand_globs(&1, @known)

      assert ~w(MyApp.Api.Digest MyApp.DigestMailer) == expand.(~w(*digest*))
      assert ~w(MyApp.Api.Digest MyApp.Api.Sync) == expand.(~w(MyApp.Api.*))
      assert ~w(MyApp.Api.Digest) == expand.(~w(*.digest))
      assert ~w(MyApp.Api.Digest MyApp.DigestMailer) == expand.(~w(my*app*digest*))
      assert ~w(Unknown.Worker Other.Worker) == expand.(~w(Unknown.Worker other*))
      assert ~w(MyApp.Api.Sync) == expand.(~w(MyApp.Api.Sync *sync))
      assert [] == expand.(~w(*missing* *Api))
    end
  end
end

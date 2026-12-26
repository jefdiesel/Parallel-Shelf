// Tests for the reader of Parallel Wiki's pages (core/src/parallel_wiki.h), on pages made up here.
#include "parallel_wiki.h"

#include <QCoreApplication>
#include <QJsonDocument>

#include <cstdio>

namespace {
int gFailures = 0;
void check(bool cond, const char *msg)
{
    if (!cond) { std::fprintf(stderr, "PARALLEL_WIKI_FAIL: %s\n", msg); ++gFailures; }
}
QJsonObject read(const char *html, const char *path) { return ParallelWikiReader().read(QString::fromUtf8(html), QString::fromUtf8(path)); }
QString s(const QJsonObject &page, int i, const char *k) { return page["blocks"].toArray().at(i).toObject()[QLatin1String(k)].toString(); }
QString path(const char *p) { return parallelWikiPath(QString::fromUtf8(p)); }

void testPaths()
{
    check(path("") == "/" && path("/") == "/", "main page");
    check(path("https://parallelwiki.org/wiki/articles/the-parallel-polis#notes") == "/wiki/articles/the-parallel-polis", "a full address, its place cut off");
    check(path("/atlas?view=list&sort=country") == "/atlas?view=list&sort=country", "the atlas as a list");
    check(path("/wiki/articles?tag=lan%20issue%202") == "/wiki/articles?tag=lan%20issue%202", "a topic");
    check(path("/search?q=polis%26x").size() > 0, "a search");
    for (const char *bad : { "/wiki/articles/x/edit", "/user/someone", "/new?ns=projects", "//evil.example/", "/wiki/../etc", "/wiki/a b", "https://parallelwiki.org.evil.example/wiki/x",
                             "/wiki/articles?next=x", "/recent\r\nHost: x", "file:///etc/passwd", "/search?q=<x>", "/media/x.webp" })
        check(path(bad).isEmpty(), bad);
}

void testArticle()
{
    const QJsonObject p = read(
        "<html><nav>outside</nav><main><article><header><nav aria-label=\"Breadcrumb\"><a href=\"/\">Wiki</a><svg><path/></svg><a href=\"/wiki/a\">As</a></nav><h1>A &amp; B</h1><div><span>E</span><span>Updated <!-- -->3 Oct 2026<!-- --> by "
        "<a href=\"/user/x\">Some One</a></span><span>|</span><span>4<!-- --> min read</span></div></header>"
        "<div><nav><a href=\"/wiki/a/b/edit\">Edit</a></nav></div><dl><div><dt>Where</dt><dd>Here, There</dd></div></dl>"
        "<p>One <strong>bold <em>both</em></strong> and\n a <a href=\"/wiki/concepts/x\">page</a>, <a href=\"https://example.org/?a=1&amp;b=2\">outside</a>, "
        "<a href=\"javascript:alert(1)\">nothing</a>, <a href=\"http://plain.example/\">plain</a> &lt;img src=x&gt;<script>bad()</script>.</p>"
        "<h2>Head<a href=\"/wiki/a/b/edit?section=0\" aria-label=\"Edit section: Head\">edit</a></h2>"
        "<ol><li>first</li><li><p>second</p><ul><li>under it</li></ul></li></ol><blockquote><p>quoted</p></blockquote>"
        "<pre><code>a  b\nc</code></pre><table><thead><tr><th>N</th><th>What</th></tr></thead><tbody><tr><td>1</td><td><b>x</b></td></tr></tbody></table>"
        "<img src=\"/media/a.webp\" alt=\"A map\"><footer><p>never</p></footer></article><p>after</p></main>", "/wiki/a/b");
    check(p["title"].toString() == "A & B" && p["article"].toBool(), "title");
    check(p["updated"].toString() == "3 Oct 2026" && p["by"].toString() == "Some One" && p["minutes"].toInt() == 4, "when, by whom, how long");
    check(p["crumbs"].toArray().size() == 2 && p["crumbs"].toArray().at(1).toArray() == QJsonArray({ "As", "/wiki/a" }), "the way to it");
    check(p["facts"].toArray().at(0).toArray().at(1).toString() == "Here, There", "facts");
    check(s(p, 0, "s") == "One <b>bold <i>both</i></b> and a <a href=\"/wiki/concepts/x\">page</a>, <a href=\"https://example.org/?a=1&amp;b=2\">outside</a>, nothing, plain &lt;img src=x&gt;.", "a paragraph with its marks");
    check(s(p, 1, "t") == "h" && s(p, 1, "s") == "Head", "a heading without its edit link");
    check(s(p, 2, "m") == "1." && s(p, 3, "m") == "2." && s(p, 3, "s") == "second", "numbered items");
    check(s(p, 4, "s") == "under it" && p["blocks"].toArray().at(4).toObject()["n"].toInt() == 2, "an item under an item");
    check(s(p, 5, "s") == "quoted" && p["blocks"].toArray().at(5).toObject()["q"].toBool(), "a quotation");
    check(s(p, 6, "t") == "code" && s(p, 6, "s") == "a  b\nc", "code keeps its spaces and lines");
    check(p["blocks"].toArray().at(7).toObject()["h"].toBool() && p["blocks"].toArray().at(8).toObject()["c"].toArray().at(1).toString() == "<b>x</b>", "a table");
    check(s(p, 9, "s") == "[Picture: A map]" && p["blocks"].toArray().size() == 10, "a picture is named, and nothing after the article is read");
}

void testLists()
{
    const QJsonObject l = read(
        "<main><p>Topic</p><h1>Articles</h1><p>All of it.</p><ul aria-label=\"Filter by topic\"><li><a href=\"/wiki/articles\">All</a></li><li><a href=\"/wiki/articles?tag=x\">x <span>12</span></a></li></ul>"
        "<ul><li><a href=\"/wiki/articles/one\"><span>O</span><span><span><span>One</span><span>4 views</span></span><span> About one</span></span></a></li><li>no link</li></ul>"
        "<nav aria-label=\"Pages\"><ul><li><a href=\"/wiki/articles\">1</a></li><li><a href=\"/wiki/articles?page=2\">2</a></li></ul></nav></main>", "/wiki/articles");
    check(s(l, 0, "s") == "All of it.", "what stands over the name is left out");
    check(s(l, 1, "t") == "topic" && s(l, 2, "n") == "12", "topics with their numbers");
    check(s(l, 3, "t") == "row" && s(l, 3, "s") == "One" && l["blocks"].toArray().at(3).toObject()["l"].toArray().at(0).toString() == "About one" && s(l, 3, "v") == "4 views" && s(l, 3, "p") == "/wiki/articles/one", "a row");
    check(s(l, 5, "s") == "Page 2" && s(l, 5, "p") == "/wiki/articles?page=2" && l["blocks"].toArray().size() == 6, "the further pages");

    const QJsonObject r = read(
        "<main><h1>Recent changes</h1><ol><li><div><span>24 Dec 2026, 11:40</span><span>(<a href=\"/wiki/circles/a/diff?from=1&amp;to=2\">diff</a> | <a href=\"/wiki/circles/a/history\">hist</a>)</span>"
        "<a href=\"/wiki/circles/a\">Aa</a><span>in Circles</span><abbr>N</abbr><span>(+28)</span><span>\xC2\xB7</span><a href=\"/user/w\">w</a><span>(why)</span></div></li></ol></main>", "/recent");
    check(s(r, 0, "w") == "24 Dec 2026, 11:40" && s(r, 0, "s") == "Aa" && s(r, 0, "p") == "/wiki/circles/a", "an edit: when, and which page");
    check(r["blocks"].toArray().at(0).toObject()["l"].toArray() == QJsonArray({ "in Circles", "N", "(+28)", "w", "(why)" }), "and what it was");

    const QJsonObject a = read("<main><h1>Who</h1><ul><li><a href=\"/wiki/circles/b\"><span>Germany</span><span></span><span>Berlin</span><span>Circles</span></a></li></ul></main>", "/atlas?view=list&sort=country");
    check(s(a, 0, "g") == "Germany" && s(a, 0, "s") == "Berlin", "the atlas by country");
    const QJsonObject f = read("<main><h1>P</h1><a href=\"/wiki/projects/w\"><span>W</span><span>Featured \xC2\xB7 Wallets</span><h3>Wallez</h3><p>A wallet</p></a><p><a href=\"/wiki/x\">In</a> words</p><aside><h2>Help</h2><ul><li><a href=\"/wiki/y\">Do</a></li></ul></aside><p>z</p></main>", "/wiki/projects");
    check(s(f, 0, "t") == "row" && s(f, 0, "s") == "Wallez" && s(f, 1, "t") == "p", "a card is a row, a link in words stays in them");
    check(f["blocks"].toArray().at(2).toObject()["k"].toBool() && f["blocks"].toArray().at(3).toObject()["k"].toBool() && !f["blocks"].toArray().at(4).toObject().contains("k"), "what stands aside is marked");
}

void testBroken()
{
    check(read("no page at all", "/").isEmpty(), "no main part");
    for (const char *b : { "<main><h1>x", "<main><h1>x</h1><p>a<b", "<main><h1>x</h1></li></ul></ol></table></blockquote></a></b><p>y</p>", "<main><!-- never closed", "<main><h1>x</h1><a href=\"/wiki/x", "<main><li><li><a href=\"/wiki/x\"><li>" })
        read(b, "/");
    QString many = QStringLiteral("<main><h1>x</h1>");
    for (int i = 0; i < 9000; ++i) many += QStringLiteral("<ul><li><b><p>y</p>");
    check(ParallelWikiReader().read(many, QStringLiteral("/wiki/x"))["blocks"].toArray().size() <= kParallelWikiMaxBlocks, "never more than so many blocks");
    QElapsedTimer t; t.start();
    ParallelWikiReader().read(QStringLiteral("<main>") + QString(3000000, QLatin1Char('<')), QStringLiteral("/"));
    ParallelWikiReader().read(QStringLiteral("<main><p>") + QStringLiteral("&").repeated(3000000), QStringLiteral("/"));
    check(t.elapsed() < 4000, "a page made to be slow is not");
    t.start();
    ParallelWikiReader().read(QStringLiteral("<main><header>Updated 1 a 2000 by ") + QString(400000, QLatin1Char('1')) + QStringLiteral("<br>x</header>"), QStringLiteral("/"));
    ParallelWikiReader().read(QStringLiteral("<main><header>") + QStringLiteral("Updated 1 a 2000 by a ").repeated(20000) + QStringLiteral("<br>x</header>"), QStringLiteral("/"));
    ParallelWikiReader().read(QStringLiteral("<main><ul><li><a href=\"/wiki/x\">") + QString(2000000, QLatin1Char('[')) + QStringLiteral("]x](y)</a></li></ul>"), QStringLiteral("/search?q=x"));
    check(t.elapsed() < 2000, "nor is one with a long line about itself, or a long row");
    QString err;
    check(parallelWikiRead(QStringLiteral("/user/x"), &err).isEmpty() && err == QStringLiteral("This is not a page of Parallel Wiki."), "another address is never asked");
    check(!parallelShelfFreeBooksValidateUrlHost(QUrl(QStringLiteral("https://parallelwiki.org.evil.example/")), ParallelShelfFreeBooksHostPolicy::ParallelWikiOnly, &err), "nor another host");
    check(parallelShelfFreeBooksValidateUrlHost(QUrl(QStringLiteral("https://parallelwiki.org/recent")), ParallelShelfFreeBooksHostPolicy::ParallelWikiOnly, &err), "its own is");
}
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    testPaths(); testArticle(); testLists(); testBroken();
    if (gFailures) { std::fprintf(stderr, "PARALLEL_WIKI: %d failed\n", gFailures); return 1; }
    std::printf("PARALLEL_WIKI_OK\n");
    return 0;
}

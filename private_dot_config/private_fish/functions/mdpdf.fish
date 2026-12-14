function mdpdf --description 'Markdown -> PDF di sola lettura in /tmp, poi lo apre'
    if not test -f "$argv[1]"
        echo "Uso: mdpdf <file.md>" >&2
        return 1
    end
    for cmd in pandoc weasyprint
        if not type -q $cmd
            echo "mdpdf: manca '$cmd'" >&2
            return 1
        end
    end

    # weasyprint (mise/pipx) trova pango via dlopen: su macOS le lib brew non sono nel path di default
    test -d /opt/homebrew/lib; and set -lx DYLD_FALLBACK_LIBRARY_PATH /opt/homebrew/lib

    set src $argv[1]
    set name (path basename -E $src)
    set out /tmp/$name.pdf
    set tmpdir (mktemp -d -t mdpdf)
    set css $tmpdir/style.css

    echo '
@page { size: A4; margin: 2cm; }
body { font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; font-size: 10pt; line-height: 1.5; color: #24292f; }
h1, h2 { border-bottom: 1px solid #d0d7de; padding-bottom: .2em; }
h1, h2, h3 { break-after: avoid; }
pre, table, img { break-inside: avoid; }
img { max-width: 100%; }
a { color: #0969da; text-decoration: none; }
blockquote { margin: 1em 0; padding: 0 1em; color: #57606a; border-left: 4px solid #d0d7de; }
pre { background: #f6f8fa; border: 1px solid #d0d7de; padding: 12px; border-radius: 6px; white-space: pre-wrap; word-wrap: break-word; font-size: 8.5pt; }
code { font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; background: #f6f8fa; padding: 2px 4px; border-radius: 3px; }
pre code { background: none; padding: 0; }
table { border-collapse: collapse; width: 100%; margin: 1em 0; }
th, td { border: 1px solid #d0d7de; padding: 6px 10px; text-align: left; }
th { background: #f6f8fa; }
' >$css

    # rimuove l'eventuale PDF precedente (era read-only)
    command rm -f $out

    # pandoc lancia il motore via shell (SIP droppa DYLD_*): HTML con pandoc, PDF con weasyprint diretto
    set html $tmpdir/out.html
    pandoc $src -f markdown+lists_without_preceding_blankline -s -o $html \
        --css=$css \
        --syntax-highlighting=pygments \
        --metadata pagetitle=$name
    and weasyprint -u (path resolve (path dirname $src))/ $html $out
    set rc $status
    command rm -rf $tmpdir
    test $rc -eq 0; or return $rc

    chmod 444 $out

    if type -q open
        open $out
    else if type -q xdg-open
        xdg-open $out
    else
        echo "PDF salvato in: $out"
    end
end

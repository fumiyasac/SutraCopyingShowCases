#!/bin/bash
# Fails if a Swift string literal in the app source contains Japanese
# characters. Comments are allowed Japanese, so `//...` is stripped from
# each line before matching.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

exec perl -CSD -ne '
    use utf8;
    BEGIN { our $hits = 0 }
    (my $stripped = $_) =~ s{//.*$}{};
    if ($stripped =~ /"[^"]*[\x{3040}-\x{30ff}\x{4e00}-\x{9fff}\x{ff00}-\x{ff9f}][^"]*"/) {
        print STDERR "$ARGV:$.: $_";
        our $hits++;
    }
    END {
        if ($hits > 0) {
            print STDERR "Non-English string literal(s) found. App copy must be English (spec \x{00A7}04).\n";
            exit 1;
        }
    }
' $(find iOSApplication/Sources iOSApplication/App/SutraCopyingShowCases -name '*.swift' -type f)

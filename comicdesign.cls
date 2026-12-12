%% comicdesign.cls
%% A LaTeX class for laid-out comic treatments.
%% Copyright (C) 2026 Enrico Daga
%% Licensed under the LaTeX Project Public License 1.3c.
\NeedsTeXFormat{LaTeX2e}[2020/10/01]
\ProvidesClass{comicdesign}[2026/12/12 v0.1 Laid-out comic treatments]

%% ------------------------------------------------------------------
%% Class options
%% ------------------------------------------------------------------
\RequirePackage{kvoptions}
\SetupKeyvalOptions{family=comicdesign, prefix=cd@opt@}
\DeclareBoolOption[true]{draft}
\DeclareComplementaryOption{final}{draft}
\DeclareStringOption[a4]{format}
\ProcessKeyvalOptions*
% Do not pass our options (e.g. draft) to the base class or to other
% packages: graphicx, for instance, would stop including images.
\let\@classoptionslist\@empty

\LoadClass[10pt]{article}

\RequirePackage{iftex}
\RequirePackage{geometry}
\RequirePackage{tikz}
\usetikzlibrary{calc}

% Unicode engine (LuaLaTeX/XeLaTeX): used in later steps for OpenType fonts.
\newif\ifcd@unicode
\iftutex \cd@unicodetrue \else \cd@unicodefalse \fi

%% ------------------------------------------------------------------
%% Settings
%% ------------------------------------------------------------------
\def\cd@parsegrid#1x#2\@nil{\def\cd@gridcols{#1}\def\cd@gridrows{#2}}

\pgfkeys{
  /comicdesign/.is family, /comicdesign,
  paper width/.store in   = \cd@paperw,
  paper height/.store in  = \cd@paperh,
  bleed/.store in         = \cd@bleed,
  margin top/.store in    = \cd@mtop,
  margin bottom/.store in = \cd@mbottom,
  margin inner/.store in  = \cd@minner,
  margin outer/.store in  = \cd@mouter,
  margin/.style = {margin top=#1, margin bottom=#1,
                   margin inner=#1, margin outer=#1},
  grid/.code    = {\cd@parsegrid#1\@nil},
  gutter/.store in        = \cd@gutter,
  layout/.store in        = \cd@layout,
  % defaults
  bleed = 3mm, margin = 12mm, grid = 3x4, gutter = 4mm, layout = {2,2,2},
}

% Paper formats (trim size, i.e. the final page)
\def\cd@fmt@a{a4}\def\cd@fmt@b{us-comic}\def\cd@fmt@c{bd}\def\cd@fmt@d{custom}
\edef\cd@tmp{\cd@opt@format}
\ifx\cd@tmp\cd@fmt@a
  \pgfkeys{/comicdesign/.cd, paper width=210mm, paper height=297mm}
\else\ifx\cd@tmp\cd@fmt@b
  \pgfkeys{/comicdesign/.cd, paper width=6.625in, paper height=10.1875in}
\else\ifx\cd@tmp\cd@fmt@c
  \pgfkeys{/comicdesign/.cd, paper width=240mm, paper height=320mm}
\else\ifx\cd@tmp\cd@fmt@d
  \pgfkeys{/comicdesign/.cd, paper width=210mm, paper height=297mm}
\else
  \ClassWarning{comicdesign}{Unknown format `\cd@opt@format'; using a4}
  \pgfkeys{/comicdesign/.cd, paper width=210mm, paper height=297mm}
\fi\fi\fi\fi

\newcommand\comicsetup[1]{\pgfkeys{/comicdesign/.cd,#1}}

%% ------------------------------------------------------------------
%% Physical page: trim size + bleed on every side, no margins
%% ------------------------------------------------------------------
\newlength\cd@totalw
\newlength\cd@totalh
\AddToHook{begindocument/before}{%
  \setlength\cd@totalw{\dimexpr\cd@paperw+2\dimexpr\cd@bleed\relax\relax}%
  \setlength\cd@totalh{\dimexpr\cd@paperh+2\dimexpr\cd@bleed\relax\relax}%
  \geometry{papersize={\cd@totalw,\cd@totalh},
            margin=0pt, nohead, nofoot, nomarginpar}%
}
\pagestyle{empty}
\setlength\parindent{0pt}
\setlength\topskip{0pt}

%% ------------------------------------------------------------------
%% Draft colours
%% ------------------------------------------------------------------
\colorlet{cd@bleedcolor}{black!8}
\colorlet{cd@trimcolor}{black}
\colorlet{cd@safecolor}{blue!60}
\colorlet{cd@gridcolor}{cyan!50}
\colorlet{cd@labelcolor}{black!50}

%% ------------------------------------------------------------------
%% Page geometry, computed for each comic page
%% ------------------------------------------------------------------
\newcounter{comicpage}
\newif\ifcd@recto

\newcommand\cd@pagegeometry{%
  % Odd pages are right-hand (recto): inner margin on the left.
  \ifodd\value{comicpage}
    \cd@rectotrue \let\cd@mleft\cd@minner \let\cd@mright\cd@mouter
  \else
    \cd@rectofalse \let\cd@mleft\cd@mouter \let\cd@mright\cd@minner
  \fi
  % Safe (live) area, from the bottom-left corner of the physical page
  \pgfmathsetlengthmacro\cd@safex{\cd@bleed+\cd@mleft}%
  \pgfmathsetlengthmacro\cd@safey{\cd@bleed+\cd@mbottom}%
  \pgfmathsetlengthmacro\cd@safew{\cd@paperw-\cd@mleft-\cd@mright}%
  \pgfmathsetlengthmacro\cd@safeh{\cd@paperh-\cd@mtop-\cd@mbottom}%
  % Grid cells
  \pgfmathsetlengthmacro\cd@cellw
    {(\cd@safew-(\cd@gridcols-1)*\cd@gutter)/\cd@gridcols}%
  \pgfmathsetlengthmacro\cd@cellh
    {(\cd@safeh-(\cd@gridrows-1)*\cd@gutter)/\cd@gridrows}%
}

% \cd@cell{col}{row}: defines coordinates (cd-cell-sw) and (cd-cell-ne).
% Columns are counted from the left, rows from the top, both from 1.
\newcommand\cd@cell[2]{%
  \pgfmathsetlengthmacro\cd@x{\cd@safex+(#1-1)*(\cd@cellw+\cd@gutter)}%
  \pgfmathsetlengthmacro\cd@y{\cd@safey+\cd@safeh-#2*\cd@cellh-(#2-1)*\cd@gutter}%
  \coordinate (cd-cell-sw) at (\cd@x,\cd@y);
  \coordinate (cd-cell-ne) at ($(cd-cell-sw)+(\cd@cellw,\cd@cellh)$);
}

%% ------------------------------------------------------------------
%% Draft decorations
%% ------------------------------------------------------------------
\newcommand\cd@drawdraft{%
  % bleed area
  \fill[cd@bleedcolor, even odd rule]
    (cd-paper-sw) rectangle (cd-paper-ne)
    (cd-trim-sw) rectangle (cd-trim-ne);
  % grid
  \foreach \cd@c in {1,...,\cd@gridcols} {
    \foreach \cd@r in {1,...,\cd@gridrows} {
      \cd@cell{\cd@c}{\cd@r}
      \draw[cd@gridcolor, line width=0.3pt] (cd-cell-sw) rectangle (cd-cell-ne);
      \node[anchor=north west, inner sep=1pt, text=cd@gridcolor,
            font=\sffamily\tiny] at (cd-cell-sw |- cd-cell-ne)
        {\cd@c,\cd@r};
    }
  }
  % safe area
  \draw[cd@safecolor, dashed, line width=0.4pt]
    (cd-safe-sw) rectangle (cd-safe-ne);
  % trim
  \draw[cd@trimcolor, line width=0.4pt] (cd-trim-sw) rectangle (cd-trim-ne);
  % page label
  \node[anchor=north west, inner sep=0pt, text=cd@labelcolor,
        font=\sffamily\scriptsize]
    at ($(cd-trim-sw |- cd-trim-ne)+(2mm,-2mm)$)
    {Page \thecomicpage\ \textperiodcentered\ \ifcd@recto right\else left\fi};
}

%% ------------------------------------------------------------------
%% The comicpage environment
%% ------------------------------------------------------------------
\NewDocumentEnvironment{comicpage}{O{}}{%
  \clearpage
  \stepcounter{comicpage}%
  \pgfkeys{/comicdesign/.cd,#1}%
  \cd@pagegeometry
  \noindent
  \begin{tikzpicture}
    \useasboundingbox (0,0) rectangle (\cd@totalw,\cd@totalh);
    \coordinate (cd-paper-sw) at (0,0);
    \coordinate (cd-paper-ne) at (\cd@totalw,\cd@totalh);
    \coordinate (cd-trim-sw)  at (\cd@bleed,\cd@bleed);
    \coordinate (cd-trim-ne)  at ($(cd-trim-sw)+(\cd@paperw,\cd@paperh)$);
    \coordinate (cd-safe-sw)  at (\cd@safex,\cd@safey);
    \coordinate (cd-safe-ne)  at ($(cd-safe-sw)+(\cd@safew,\cd@safeh)$);
    \ifcd@opt@draft \cd@drawdraft \fi
}{%
  \end{tikzpicture}%
  \clearpage
}

\endinput
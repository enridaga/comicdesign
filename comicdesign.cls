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
\usetikzlibrary{calc, shapes.geometric, shapes.misc}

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

%% ------------------------------------------------------------------
%% Draft colours
%% ------------------------------------------------------------------
\colorlet{cd@bleedcolor}{black!8}
\colorlet{cd@trimcolor}{black}
\colorlet{cd@safecolor}{blue!60}
\colorlet{cd@gridcolor}{cyan!50}
\colorlet{cd@labelcolor}{black!50}

%% ------------------------------------------------------------------
%% Frame styles
%% ------------------------------------------------------------------
\tikzset{
  cd frame/normal/.style    = {draw=black, line width=0.8pt},
  cd frame/thin/.style      = {draw=black, line width=0.4pt},
  cd frame/thick/.style     = {draw=black, line width=1.6pt},
  cd frame/rounded/.style   = {draw=black, line width=0.8pt},
  cd frame/flashback/.style = {draw=black, line width=0.6pt,
                               dash pattern=on 4pt off 2pt},
  cd frame/none/.style      = {draw=none},
}
% \defframestyle{name}{TikZ options}
\newcommand\defframestyle[2]{\tikzset{cd frame/#1/.style={#2}}}

%% ------------------------------------------------------------------
%% Helpers
%% ------------------------------------------------------------------
% \cd@len{\out}{value}{reference length}
% A value with a unit is a length; a plain number is a fraction of the
% reference length.
\newcommand\cd@len[3]{%
  \pgfmathparse{#2}%
  \ifpgfmathunitsdeclared
    \edef#1{\pgfmathresult pt}%
  \else
    \let\cd@tmpv\pgfmathresult
    \pgfmathsetlengthmacro#1{\cd@tmpv*(#3)}%
  \fi}
\def\cd@zapsides#1{\edef\cd@sides{\zap@space#1 \@empty}}
\def\cd@splitpair#1,#2\@nil{\def\cd@first{#1}\def\cd@second{#2}}
% range "a-b" or single "a"
\def\cd@range#1{\in@{-}{#1}%
  \ifin@ \cd@range@#1\@nil \else \def\cd@from{#1}\def\cd@to{#1}\fi}
\def\cd@range@#1-#2\@nil{\def\cd@from{#1}\def\cd@to{#2}}

%% ------------------------------------------------------------------
%% Canvas geometry
%% A canvas is one page, or two pages side by side for a spread.
%% Origin of TikZ coordinates: bottom-left corner of the paper (bleed
%% included) of the (left) page.
%% ------------------------------------------------------------------
\newcounter{comicpage}
\newif\ifcd@recto
\newif\ifcd@spread

\newcommand\cd@canvasgeometry{%
  \ifcd@spread
    \pgfmathsetlengthmacro\cd@canvasw{2*\cd@paperw}%
    \let\cd@mleft\cd@mouter \let\cd@mright\cd@mouter
  \else
    \let\cd@canvasw\cd@paperw
    % Odd pages are right-hand (recto): inner margin on the left.
    \ifodd\value{comicpage}
      \cd@rectotrue \let\cd@mleft\cd@minner \let\cd@mright\cd@mouter
    \else
      \cd@rectofalse \let\cd@mleft\cd@mouter \let\cd@mright\cd@minner
    \fi
  \fi
  \pgfmathsetlengthmacro\cd@canvastotalw{\cd@canvasw+2*\cd@bleed}%
  % Safe (live) area
  \pgfmathsetlengthmacro\cd@safex{\cd@bleed+\cd@mleft}%
  \pgfmathsetlengthmacro\cd@safey{\cd@bleed+\cd@mbottom}%
  \pgfmathsetlengthmacro\cd@safew{\cd@canvasw-\cd@mleft-\cd@mright}%
  \pgfmathsetlengthmacro\cd@safeh{\cd@paperh-\cd@mtop-\cd@mbottom}%
  % Grid cells
  \pgfmathsetlengthmacro\cd@cellw
    {(\cd@safew-(\cd@gridcols-1)*\cd@gutter)/\cd@gridcols}%
  \pgfmathsetlengthmacro\cd@cellh
    {(\cd@safeh-(\cd@gridrows-1)*\cd@gutter)/\cd@gridrows}%
}

% \cd@cellbox{c1}{c2}{r1}{r2}: box covering columns c1..c2, rows r1..r2
% (rows from the top). Sets \cd@bx \cd@by (south-west) \cd@bw \cd@bh.
\newcommand\cd@cellbox[4]{%
  \pgfmathsetlengthmacro\cd@bx{\cd@safex+(#1-1)*(\cd@cellw+\cd@gutter)}%
  \pgfmathsetlengthmacro\cd@bw{(#2-#1+1)*\cd@cellw+(#2-#1)*\cd@gutter}%
  \pgfmathsetlengthmacro\cd@bh{(#4-#3+1)*\cd@cellh+(#4-#3)*\cd@gutter}%
  \pgfmathsetlengthmacro\cd@by
    {\cd@safey+\cd@safeh-#4*\cd@cellh-(#4-1)*\cd@gutter}%
}

% \cd@layoutbox{slot}: box of the n-th automatic slot of the layout.
\newcommand\cd@layoutbox[1]{%
  % number of rows and total weight
  \cd@nrows=0 \def\cd@wsum{0}%
  \@for\cd@n:=\cd@layout\do{\advance\cd@nrows by 1 }%
  \ifx\cd@rowheights\@empty
    \edef\cd@wsum{\the\cd@nrows}%
  \else
    \@for\cd@n:=\cd@rowheights\do{\pgfmathsetmacro\cd@wsum{\cd@wsum+\cd@n}}%
  \fi
  % find row and column of the slot
  \cd@k=#1 \cd@row=0 \def\cd@found{0}%
  \@for\cd@n:=\cd@layout\do{%
    \ifnum\cd@found=0
      \advance\cd@row by 1
      \ifnum\cd@k>\cd@n\relax \advance\cd@k by -\cd@n\relax
      \else \edef\cd@found{1}\edef\cd@col{\the\cd@k}\edef\cd@ncols{\cd@n}%
      \fi
    \fi}%
  \ifnum\cd@found=0
    \ClassWarning{comicdesign}{Panel slot #1 exceeds the layout;
      using the whole safe area}%
    \let\cd@bx\cd@safex \let\cd@by\cd@safey
    \let\cd@bw\cd@safew \let\cd@bh\cd@safeh
  \else
    % weights of the rows above and of this row
    \def\cd@wabove{0}\def\cd@wrow{1}\cd@i=0
    \ifx\cd@rowheights\@empty
      \pgfmathsetmacro\cd@wabove{\the\cd@row-1}%
    \else
      \@for\cd@n:=\cd@rowheights\do{\advance\cd@i by 1
        \ifnum\cd@i<\cd@row \pgfmathsetmacro\cd@wabove{\cd@wabove+\cd@n}\fi
        \ifnum\cd@i=\cd@row \edef\cd@wrow{\cd@n}\fi}%
    \fi
    \pgfmathsetlengthmacro\cd@unith
      {(\cd@safeh-(\the\cd@nrows-1)*\cd@gutter)/\cd@wsum}%
    \pgfmathsetlengthmacro\cd@bh{\cd@wrow*\cd@unith}%
    \pgfmathsetlengthmacro\cd@by{\cd@safey+\cd@safeh
      -\cd@wabove*\cd@unith-(\the\cd@row-1)*\cd@gutter-\cd@bh}%
    \pgfmathsetlengthmacro\cd@bw
      {(\cd@safew-(\cd@ncols-1)*\cd@gutter)/\cd@ncols}%
    \pgfmathsetlengthmacro\cd@bx{\cd@safex+(\cd@col-1)*(\cd@bw+\cd@gutter)}%
  \fi
}
\newcount\cd@nrows \newcount\cd@k \newcount\cd@row \newcount\cd@i

%% ------------------------------------------------------------------
%% Registries: characters, props, locations, times
%% ------------------------------------------------------------------
\pgfkeys{
  /comicdesign/entry/.is family, /comicdesign/entry,
  name/.store in        = \cd@e@name,
  short/.store in       = \cd@e@short,
  color/.store in       = \cd@e@color,
  mark/.store in        = \cd@e@mark,
  description/.store in = \cd@e@description,
  background/.store in  = \cd@e@background,
}

% Marks: drawn as TikZ nodes
\tikzset{
  cd mark/circle/.style   = {circle},
  cd mark/square/.style   = {rectangle},
  cd mark/triangle/.style = {regular polygon, regular polygon sides=3},
  cd mark/diamond/.style  = {diamond},
  cd mark/star/.style     = {star, star points=5, star point ratio=2.2},
  cd mark/cross/.style    = {cross out, fill=none},
}

\ExplSyntaxOn
\clist_const:Nn \c__cd_palette_clist
  { blue!70!black, red!75!black, green!50!black, orange!90!black,
    violet!80!black, teal, brown, magenta!70!black, olive, cyan!60!black }
\clist_const:Nn \c__cd_marks_clist
  { circle, square, triangle, diamond, star, cross }
\seq_new:N \g__cd_character_seq
\seq_new:N \g__cd_prop_seq
\seq_new:N \g__cd_location_seq
\seq_new:N \g__cd_time_seq
% characters and props share colours and marks, so they never coincide
\int_new:N \g__cd_mark_int
\prg_new_conditional:Npnn \__cd_if_marked:n #1 { TF, T }
  {
    \bool_lazy_or:nnTF { \str_if_eq_p:nn {#1} {character} }
      { \str_if_eq_p:nn {#1} {prop} } { \prg_return_true: } { \prg_return_false: }
  }

% #1 type, #2 key, #3 options
\cs_new_protected:Npn \cd@defentry #1 #2 #3
  {
    \cs_if_exist:cTF { cd@reg@#1@#2@name }
      { \ClassWarning{comicdesign}{#1~`#2'~redefined} }
      {
        \seq_gput_right:cn { g__cd_#1_seq } {#2}
        \__cd_if_marked:nT {#1} { \int_gincr:N \g__cd_mark_int }
      }
    \group_begin:
      \def\cd@e@name{#2}\def\cd@e@short{#2}\def\cd@e@color{}\def\cd@e@mark{}
      \def\cd@e@description{}\def\cd@e@background{}
      \pgfkeys{/comicdesign/entry/.cd,#3}
      \__cd_if_marked:nT {#1}
        {
          \tl_if_empty:NT \cd@e@color
            {
              \edef\cd@e@color{ \clist_item:Nn \c__cd_palette_clist
                { \int_mod:nn { \g__cd_mark_int - 1 } { 10 } + 1 } }
            }
          \tl_if_empty:NT \cd@e@mark
            {
              \edef\cd@e@mark{ \clist_item:Nn \c__cd_marks_clist
                { \int_mod:nn { \g__cd_mark_int - 1 } { 6 } + 1 } }
            }
        }
      \clist_map_inline:nn { name, short, color, mark, description, background }
        { \cs_gset_eq:cc { cd@reg@#1@#2@##1 } { cd@e@##1 } }
    \group_end:
  }
\cs_new_protected:Npn \cd@mapentries #1 #2 { \seq_map_inline:cn { g__cd_#1_seq } {#2} }
\cs_new:Npn \cd@ifentry #1 #2
  { \cs_if_exist:cTF { cd@reg@#1@#2@name } }
\cs_new:Npn \cd@field #1 #2 #3 { \use:c { cd@reg@#1@#2@#3 } }
\ExplSyntaxOff

\newcommand\defcharacter[2]{\cd@defentry{character}{#1}{#2}}
\newcommand\defprop[2]{\cd@defentry{prop}{#1}{#2}}
\newcommand\deflocation[2]{\cd@defentry{location}{#1}{#2}}
\newcommand\deftime[2]{\cd@defentry{time}{#1}{#2}}

% \cd@show{type}{key}{field}: the field, or a red ?key? with a warning
\newcommand\cd@undefined[2]{%
  \ClassWarning{comicdesign}{Undefined #1 `#2'}%
  \textcolor{red}{?#2?}}
\newcommand\cd@show[3]{%
  \cd@ifentry{#1}{#2}{\cd@field{#1}{#2}{#3}}{\cd@undefined{#1}{#2}}}

% \cd@markpic{mark}{colour}{size}: the mark as an inline picture
\newcommand\cd@marknode[3]{%
  \ifcsname pgfk@/tikz/cd mark/#1/.@cmd\endcsname
    \def\cd@m{#1}\else \def\cd@m{circle}\fi
  \node[cd mark/\cd@m, draw=#2, fill=#2!25, line width=0.8pt,
        minimum size=#3, inner sep=0pt]}
\newcommand\cd@markpic[3]{%
  \tikz[baseline=-0.6ex]{\cd@marknode{#1}{#2}{#3} at (0,0) {};}}

%% ------------------------------------------------------------------
%% Scenes
%% ------------------------------------------------------------------
\gdef\cd@curloc{}\gdef\cd@curtime{}
\gdef\cd@lastloc{}\gdef\cd@lasttime{}
% \scene{location}{time}: valid until the next \scene
\newcommand\scene[2]{%
  \gdef\cd@curloc{#1}\gdef\cd@curtime{#2}%
  \ifx\cd@curloc\@empty\else
    \cd@ifentry{location}{#1}{}{\ClassWarning{comicdesign}{Undefined location `#1'}}\fi
  \ifx\cd@curtime\@empty\else
    \cd@ifentry{time}{#2}{}{\ClassWarning{comicdesign}{Undefined time `#2'}}\fi
}

%% ------------------------------------------------------------------
%% Panel keys
%% ------------------------------------------------------------------
\newif\ifcd@p@float \newif\ifcd@p@fullpage \newif\ifcd@p@transparent
\pgfkeys{
  /comicdesign/row heights/.store in = \cd@rowheights,
  /comicdesign/row heights = {},
  /comicdesign/panel/.is family, /comicdesign/panel,
  id/.store in        = \cd@p@id,
  at/.store in        = \cd@p@at,
  size/.store in      = \cd@p@size,
  cells/.store in     = \cd@p@cells,
  shape/.store in     = \cd@p@shape,
  points/.store in    = \cd@p@points,
  move nw/.store in   = \cd@p@mnw,
  move ne/.store in   = \cd@p@mne,
  move sw/.store in   = \cd@p@msw,
  move se/.store in   = \cd@p@mse,
  frame/.code         = {\def\cd@p@frame{#1}\def\cd@p@framegiven{1}},
  float/.code         = {\cd@p@floattrue},
  fullpage/.code      = {\cd@p@fullpagetrue},
  transparent/.code   = {\cd@p@transparenttrue},
  bleed/.store in     = \cd@p@bleed,
  z/.code             = {\def\cd@p@z{#1}\def\cd@p@zgiven{1}},
  read/.store in      = \cd@p@read,
  rotate/.store in    = \cd@p@rotate,
  location/.store in  = \cd@p@loc,
  time/.store in      = \cd@p@time,
  background/.store in = \cd@p@background,
}
\newcommand\cd@panel@defaults{%
  \def\cd@p@id{}\def\cd@p@at{}\def\cd@p@size{}\def\cd@p@cells{}%
  \def\cd@p@shape{rectangle}\def\cd@p@points{}%
  \def\cd@p@mnw{0,0}\def\cd@p@mne{0,0}\def\cd@p@msw{0,0}\def\cd@p@mse{0,0}%
  \def\cd@p@frame{normal}\def\cd@p@framegiven{0}%
  \cd@p@floatfalse \cd@p@fullpagefalse \cd@p@transparentfalse
  \def\cd@p@bleed{}\def\cd@p@z{0}\def\cd@p@zgiven{0}%
  \def\cd@p@read{}\def\cd@p@rotate{0}%
  \let\cd@p@loc\relax \let\cd@p@time\relax \def\cd@p@background{}%
}

%% ------------------------------------------------------------------
%% The panel environment: collects the panel, drawn at the end of the page
%% ------------------------------------------------------------------
\ExplSyntaxOn
\seq_new:N \g__cd_panels_seq
\cs_new_protected:Npn \cd@resetpanels { \seq_gclear:N \g__cd_panels_seq }
\cs_new_protected:Npn \cd@addpanel #1 { \seq_gput_right:Nn \g__cd_panels_seq {#1} }
% stable sort by z
\cs_new_protected:Npn \cd@sortpanels
  {
    \seq_gsort:Nn \g__cd_panels_seq
      {
        \int_compare:nNnTF
          { \use:c { cd@panel@z@##1 } } > { \use:c { cd@panel@z@##2 } }
          { \sort_return_swapped: } { \sort_return_same: }
      }
  }
\cs_new_protected:Npn \cd@drawpanels
  { \seq_map_inline:Nn \g__cd_panels_seq { \cd@drawpanel {##1} } }
\ExplSyntaxOff

\newcount\cd@npanels   % panels in the current page
\newcount\cd@nslots    % automatic layout slots used
\newcount\cd@gpanel    % global panel number (unique key)

\NewDocumentEnvironment{panel}{O{}+b}{%
  \global\advance\cd@gpanel by 1
  \global\advance\cd@npanels by 1
  \begingroup
    \cd@panel@defaults
    \pgfkeys{/comicdesign/panel/.cd,#1}%
    % automatic slot only when no position is given
    \ifx\cd@p@at\@empty \ifx\cd@p@cells\@empty \ifcd@p@fullpage\else
      \global\advance\cd@nslots by 1
      \expandafter\xdef\csname cd@panel@slot@\the\cd@gpanel\endcsname
        {\the\cd@nslots}%
    \fi\fi\fi
    % stacking order: floats go above by default
    \ifnum\cd@p@zgiven=0 \ifcd@p@float \def\cd@p@z{1}\fi\fi
    \expandafter\xdef\csname cd@panel@z@\the\cd@gpanel\endcsname{\cd@p@z}%
    % identifier and reading order
    \ifx\cd@p@id\@empty \edef\cd@p@id{p\cd@pagelabel.\the\cd@npanels}\fi
    \ifx\cd@p@read\@empty \edef\cd@p@read{\the\cd@npanels}\fi
    \expandafter\xdef\csname cd@panel@id@\the\cd@gpanel\endcsname{\cd@p@id}%
    \expandafter\xdef\csname cd@panel@read@\the\cd@gpanel\endcsname{\cd@p@read}%
    % location and time: inherited from the current scene
    \ifx\cd@p@loc\relax \let\cd@p@loc\cd@curloc \fi
    \ifx\cd@p@time\relax \let\cd@p@time\cd@curtime \fi
    \expandafter\xdef\csname cd@panel@loc@\the\cd@gpanel\endcsname{\cd@p@loc}%
    \expandafter\xdef\csname cd@panel@time@\the\cd@gpanel\endcsname{\cd@p@time}%
    % show the scene label only when location or time change
    \def\cd@flag{0}%
    \ifx\cd@p@loc\cd@lastloc\else \def\cd@flag{1}\fi
    \ifx\cd@p@time\cd@lasttime\else \def\cd@flag{1}\fi
    \expandafter\xdef\csname cd@panel@scenelabel@\the\cd@gpanel\endcsname{\cd@flag}%
    \global\let\cd@lastloc\cd@p@loc \global\let\cd@lasttime\cd@p@time
  \endgroup
  \expandafter\gdef\csname cd@panel@opts@\the\cd@gpanel\endcsname{#1}%
  \expandafter\gdef\csname cd@panel@body@\the\cd@gpanel\endcsname{#2}%
  \expandafter\cd@addpanel\expandafter{\the\cd@gpanel}%
}{}

\newcommand\cd@setpanelkeys[1]{\pgfkeys{/comicdesign/panel/.cd,#1}}

%% ------------------------------------------------------------------
%% Drawing a panel
%% ------------------------------------------------------------------
% \cd@corner{name}{x}{y}{move}: corner with displacement; the move is
% x right, y down; plain numbers are fractions of the panel box.
\newcommand\cd@corner[4]{%
  \expandafter\cd@splitpair#4\@nil
  \cd@len\cd@dx{\cd@first}{\cd@bw}\cd@len\cd@dy{\cd@second}{\cd@bh}%
  \pgfmathsetlengthmacro\cd@cx{#2+\cd@dx}%
  \pgfmathsetlengthmacro\cd@cy{#3-\cd@dy}%
  \expandafter\edef\csname cd@P@#1\endcsname{\cd@cx,\cd@cy}%
}

\newcommand\cd@drawpanel[1]{%
  \begingroup
  \cd@panel@defaults
  \expandafter\expandafter\expandafter\cd@setpanelkeys
    \expandafter\expandafter\expandafter{\csname cd@panel@opts@#1\endcsname}%
  % ---- box: \cd@bx \cd@by \cd@bw \cd@bh
  \ifcd@p@fullpage
    \def\cd@bx{0pt}\def\cd@by{0pt}%
    \let\cd@bw\cd@canvastotalw \let\cd@bh\cd@totalhm
    \ifnum\cd@p@framegiven=0 \def\cd@p@frame{none}\fi
  \else\ifx\cd@p@at\@empty
    \ifx\cd@p@cells\@empty
      \cd@layoutbox{\csname cd@panel@slot@#1\endcsname}%
    \else
      \expandafter\cd@splitpair\cd@p@cells\@nil
      \expandafter\cd@range\expandafter{\cd@first}%
      \let\cd@cfrom\cd@from \let\cd@cto\cd@to
      \expandafter\cd@range\expandafter{\cd@second}%
      \cd@cellbox{\cd@cfrom}{\cd@cto}{\cd@from}{\cd@to}%
    \fi
  \else
    \expandafter\cd@splitpair\cd@p@at\@nil
    \cd@len\cd@ux{\cd@first}{\cd@canvasw}\cd@len\cd@uy{\cd@second}{\cd@paperh}%
    \ifx\cd@p@size\@empty \def\cd@p@size{0.3,0.2}\fi
    \expandafter\cd@splitpair\cd@p@size\@nil
    \cd@len\cd@bw{\cd@first}{\cd@canvasw}\cd@len\cd@bh{\cd@second}{\cd@paperh}%
    \pgfmathsetlengthmacro\cd@bx{\cd@bleed+\cd@ux}%
    \pgfmathsetlengthmacro\cd@by{\cd@bleed+\cd@paperh-\cd@uy-\cd@bh}%
  \fi\fi
  % ---- bleed: extend the given sides to the paper edge
  \ifx\cd@p@bleed\@empty\else
    \expandafter\cd@zapsides\expandafter{\cd@p@bleed}%
    \in@{all}{\cd@p@bleed}\ifin@ \def\cd@sides{left,right,top,bottom}\fi
    \pgfmathsetlengthmacro\cd@bxr{\cd@bx+\cd@bw}%
    \pgfmathsetlengthmacro\cd@byt{\cd@by+\cd@bh}%
    \@for\cd@s:=\cd@sides\do{%
      \def\cd@t{left}\ifx\cd@s\cd@t \def\cd@bx{0pt}\fi
      \def\cd@t{right}\ifx\cd@s\cd@t \let\cd@bxr\cd@canvastotalw\fi
      \def\cd@t{bottom}\ifx\cd@s\cd@t \def\cd@by{0pt}\fi
      \def\cd@t{top}\ifx\cd@s\cd@t \let\cd@byt\cd@totalhm\fi}%
    \pgfmathsetlengthmacro\cd@bw{\cd@bxr-\cd@bx}%
    \pgfmathsetlengthmacro\cd@bh{\cd@byt-\cd@by}%
  \fi
  % ---- corners and centre
  \pgfmathsetlengthmacro\cd@xr{\cd@bx+\cd@bw}%
  \pgfmathsetlengthmacro\cd@yt{\cd@by+\cd@bh}%
  \cd@corner{nw}{\cd@bx}{\cd@yt}{\cd@p@mnw}%
  \cd@corner{ne}{\cd@xr}{\cd@yt}{\cd@p@mne}%
  \cd@corner{se}{\cd@xr}{\cd@by}{\cd@p@mse}%
  \cd@corner{sw}{\cd@bx}{\cd@by}{\cd@p@msw}%
  \pgfmathsetlengthmacro\cd@mx{\cd@bx+\cd@bw/2}%
  \pgfmathsetlengthmacro\cd@my{\cd@by+\cd@bh/2}%
  % ---- shape path
  \def\cd@t{circle}%
  \ifx\cd@p@shape\cd@t
    \pgfmathsetlengthmacro\cd@rx{\cd@bw/2}\pgfmathsetlengthmacro\cd@ry{\cd@bh/2}%
    \edef\cd@shapepath{(\cd@mx,\cd@my) ellipse [x radius=\cd@rx, y radius=\cd@ry]}%
  \else\def\cd@t{polygon}\ifx\cd@p@shape\cd@t
    \def\cd@shapepath{}\def\cd@sep{}%
    \foreach \cd@pt in \cd@p@points {%
      \expandafter\cd@polypoint\cd@pt
      \xdef\cd@gpath{\cd@shapepath\cd@sep(\cd@cx,\cd@cy)}%
      \global\let\cd@shapepath\cd@gpath \gdef\cd@sep{ -- }}%
    \edef\cd@shapepath{\cd@shapepath -- cycle}%
  \else
    \def\cd@t{rounded}%
    \ifx\cd@p@frame\cd@t \def\cd@round{3mm}\else\def\cd@round{0pt}\fi
    \edef\cd@shapepath{($(\cd@P@nw)!0.5!(\cd@P@ne)$)
      [rounded corners=\cd@round] -- (\cd@P@ne) -- (\cd@P@se)
      -- (\cd@P@sw) -- (\cd@P@nw) -- cycle}%
  \fi\fi
  % ---- draw
  \begin{scope}[rotate around={\cd@p@rotate:(\cd@mx,\cd@my)}]
    \ifcd@p@transparent\else
      % background: panel key, else the time's background, else white
      \edef\cd@ptime{\csname cd@panel@time@#1\endcsname}%
      \ifx\cd@p@background\@empty
        \def\cd@p@background{white}%
        \ifx\cd@ptime\@empty\else
          \cd@ifentry{time}{\cd@ptime}{%
            \edef\cd@tmp{\cd@field{time}{\cd@ptime}{background}}%
            \ifx\cd@tmp\@empty\else \let\cd@p@background\cd@tmp \fi}{}%
        \fi
      \fi
      \edef\cd@tmp{\noexpand\fill[\cd@p@background] \cd@shapepath;}\cd@tmp
    \fi
    % panel coordinates for the content (bounding box of the panel)
    \coordinate (panel-sw) at (\cd@bx,\cd@by);
    \coordinate (panel-ne) at (\cd@xr,\cd@yt);
    \begin{scope}
      \edef\cd@tmp{\noexpand\clip \cd@shapepath;}\cd@tmp
      \csname cd@panel@body@#1\endcsname
    \end{scope}
    \edef\cd@tmp{\noexpand\path[cd frame/\cd@p@frame] \cd@shapepath;}\cd@tmp
    \ifcd@opt@draft
      \node[anchor=north west, inner sep=1.5pt, fill=white, fill opacity=0.7,
            text opacity=1, text=cd@labelcolor, font=\sffamily\tiny,
            align=left]
        at (\cd@bx,\cd@yt)
        {\csname cd@panel@id@#1\endcsname\
         \textperiodcentered\ \csname cd@panel@read@#1\endcsname
         \cd@scenelabel{#1}};
    \fi
  \end{scope}
  \endgroup
}
% second line of the draft label: "Location · Time"
\newcommand\cd@scenelabel[1]{%
  \if1\csname cd@panel@scenelabel@#1\endcsname
    \edef\cd@tmp{\noexpand\cd@scenelabel@
      {\csname cd@panel@loc@#1\endcsname}{\csname cd@panel@time@#1\endcsname}}%
    \cd@tmp
  \fi}
\newcommand\cd@ifblank[1]{\if\relax\detokenize{#1}\relax
  \expandafter\@firstoftwo\else\expandafter\@secondoftwo\fi}
\newcommand\cd@scenelabel@[2]{%
  \cd@ifblank{#1#2}{}{%
    \\%
    \cd@ifblank{#1}{}{\cd@show{location}{#1}{name}}%
    \cd@ifblank{#1}{}{\cd@ifblank{#2}{}{~\textperiodcentered~}}%
    \cd@ifblank{#2}{}{\cd@show{time}{#2}{name}}}}
% polygon point "(x,y)", fractions of the box, y from the top
\def\cd@polypoint(#1,#2){%
  \cd@len\cd@dx{#1}{\cd@bw}\cd@len\cd@dy{#2}{\cd@bh}%
  \pgfmathsetlengthmacro\cd@cx{\cd@bx+\cd@dx}%
  \pgfmathsetlengthmacro\cd@cy{\cd@by+\cd@bh-\cd@dy}}

%% ------------------------------------------------------------------
%% Draft decorations
%% ------------------------------------------------------------------
% physical page: bleed area
\newcommand\cd@drawbleed{%
  \fill[cd@bleedcolor, even odd rule]
    (0,0) rectangle (\cd@totalw,\cd@totalh)
    (\cd@bleed,\cd@bleed) rectangle ($(\cd@bleed,\cd@bleed)+(\cd@paperw,\cd@paperh)$);
}
% physical page: trim and label
\newcommand\cd@drawtrim[1]{%
  \draw[cd@trimcolor, line width=0.4pt]
    (\cd@bleed,\cd@bleed) rectangle ($(\cd@bleed,\cd@bleed)+(\cd@paperw,\cd@paperh)$);
  \node[anchor=north west, inner sep=0pt, text=cd@labelcolor,
        font=\sffamily\scriptsize]
    at ($(\cd@bleed,\cd@bleed)+(2mm,\cd@paperh)+(0,-2mm)$) {#1};
}
% canvas: grid, safe area, fold
\newcommand\cd@drawcanvasdraft{%
  \foreach \cd@c in {1,...,\cd@gridcols} {
    \foreach \cd@r in {1,...,\cd@gridrows} {
      \cd@cellbox{\cd@c}{\cd@c}{\cd@r}{\cd@r}
      \draw[cd@gridcolor, line width=0.3pt]
        (\cd@bx,\cd@by) rectangle ++(\cd@bw,\cd@bh);
      \node[anchor=north west, inner sep=1pt, text=cd@gridcolor,
            font=\sffamily\tiny] at (\cd@bx,\cd@by+\cd@bh) {\cd@c,\cd@r};
    }
  }
  \draw[cd@safecolor, dashed, line width=0.4pt]
    (\cd@safex,\cd@safey) rectangle ++(\cd@safew,\cd@safeh);
  \ifcd@spread
    \draw[cd@trimcolor, dash pattern=on 6pt off 3pt, line width=0.4pt]
      (\cd@bleed+\cd@paperw,0) -- ++(0,\cd@totalh);
  \fi
}

%% ------------------------------------------------------------------
%% The compendium: reference pages for the artist
%% ------------------------------------------------------------------
\newcommand\cd@comp@heading[1]{%
  \par\bigskip{\sffamily\large\bfseries #1}\par\smallskip}
\newcommand\cd@comp@entry[2]{% #1 type, #2 key
  \noindent\hangindent=8mm\hangafter=1
  \ifx\cd@comp@withmark\@empty
    \makebox[8mm][l]{\cd@comp@swatch{#1}{#2}}%
  \else
    \makebox[8mm][l]{\cd@markpic{\cd@field{#1}{#2}{mark}}%
      {\cd@field{#1}{#2}{color}}{3mm}}%
  \fi
  \textbf{\cd@field{#1}{#2}{name}}%
  \quad{\small\ttfamily #2}%
  \ifx\cd@comp@withmark\@empty\else
    \quad{\small\sffamily [\cd@field{#1}{#2}{short}]}\fi
  \edef\cd@tmp{\cd@field{#1}{#2}{description}}%
  \ifx\cd@tmp\@empty\else\newline \cd@field{#1}{#2}{description}\fi
  \par\smallskip}
\newcommand\cd@comp@swatch[2]{%
  \edef\cd@tmp{\cd@field{#1}{#2}{background}}%
  \ifx\cd@tmp\@empty\else
    \tikz[baseline=-0.6ex]\fill[\cd@tmp, draw=black!40] (-1.5mm,-1.5mm)
      rectangle (1.5mm,1.5mm);\fi}
\newcommand\cd@comp@section[3]{% #1 type, #2 title, #3 with mark (1) or not
  \cd@ifanyentry{#1}{%
    \cd@comp@heading{#2}%
    \if1#3\def\cd@comp@withmark{x}\else\def\cd@comp@withmark{}\fi
    \cd@mapentries{#1}{\cd@comp@entry{#1}{##1}}}{}}
\ExplSyntaxOn
\cs_new:Npn \cd@ifanyentry #1
  { \seq_if_empty:cTF { g__cd_#1_seq } { \use_ii:nn } { \use_i:nn } }
\ExplSyntaxOff

% \printcompendium[title]
\NewDocumentCommand\printcompendium{O{Compendium}}{%
  \clearpage
  \pgfmathsetlengthmacro\cd@cm{\cd@bleed+20mm}%
  \newgeometry{margin=\cd@cm}%
  \begingroup
  \raggedright
  {\sffamily\LARGE\bfseries #1\par}\medskip
  \cd@comp@section{character}{Characters}{1}%
  \cd@comp@section{prop}{Props}{1}%
  \cd@comp@section{location}{Locations}{0}%
  \cd@comp@section{time}{Times}{0}%
  \par\endgroup
  \restoregeometry
}

%% ------------------------------------------------------------------
%% Rendering a physical page
%% ------------------------------------------------------------------
% \cd@physicalpage{x shift of the canvas}{label}
\newcommand\cd@physicalpage[2]{%
  \noindent
  \begin{tikzpicture}
    \useasboundingbox (0,0) rectangle (\cd@totalw,\cd@totalh);
    \clip (0,0) rectangle (\cd@totalw,\cd@totalh);
    \ifcd@opt@draft \cd@drawbleed \fi
    \begin{scope}[xshift=#1]
      \ifcd@opt@draft \cd@drawcanvasdraft \fi
      \cd@drawpanels
    \end{scope}
    \ifcd@opt@draft \cd@drawtrim{#2}\fi
  \end{tikzpicture}%
  \clearpage
}

\newcommand\cd@begincanvas[1]{%
  \clearpage
  \pgfkeys{/comicdesign/.cd,#1}%
  \global\cd@npanels=0 \global\cd@nslots=0
  \cd@resetpanels
  \edef\cd@totalhm{\the\cd@totalh}%
}

%% ------------------------------------------------------------------
%% The comicpage environment
%% ------------------------------------------------------------------
\NewDocumentEnvironment{comicpage}{O{}+b}{%
  \cd@spreadfalse
  \stepcounter{comicpage}%
  \edef\cd@pagelabel{\thecomicpage}%
  \cd@begincanvas{#1}%
  \cd@canvasgeometry
  #2%
  \cd@sortpanels
  \cd@physicalpage{0pt}%
    {Page \thecomicpage\ \textperiodcentered\ \ifcd@recto right\else left\fi}%
}{}

%% ------------------------------------------------------------------
%% The comicspread environment: two facing pages (left page even)
%% ------------------------------------------------------------------
\NewDocumentEnvironment{comicspread}{O{}+b}{%
  \ifodd\value{comicpage}\else
    \ClassWarning{comicdesign}{A spread must start on a left (even) page;
      inserting a blank page}%
    \stepcounter{comicpage}%
    \null\clearpage
  \fi
  \cd@spreadtrue
  \stepcounter{comicpage}%
  \edef\cd@pagelabel{\thecomicpage}%
  \cd@begincanvas{#1}%
  \cd@canvasgeometry
  #2%
  \cd@sortpanels
  \cd@physicalpage{0pt}%
    {Page \thecomicpage\ \textperiodcentered\ left (spread)}%
  \stepcounter{comicpage}%
  \cd@physicalpage{-\cd@paperw}%
    {Page \thecomicpage\ \textperiodcentered\ right (spread)}%
}{}

\endinput
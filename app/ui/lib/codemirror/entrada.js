// Punto de entrada para fabricar app/ui/lib/codemirror/codemirror.js (un solo fichero clásico que deja todo en window.CM)
import { EditorState, StateField, StateEffect, RangeSetBuilder, EditorSelection, Transaction, Annotation, Compartment, Prec } from '@codemirror/state';
import { EditorView, Decoration, WidgetType, ViewPlugin, MatchDecorator, keymap, drawSelection, dropCursor, highlightSpecialChars, rectangularSelection, lineNumbers, highlightActiveLineGutter } from '@codemirror/view';
import { defaultKeymap, history, historyKeymap, undo, redo, indentWithTab } from '@codemirror/commands';
import { StreamLanguage, syntaxHighlighting, HighlightStyle, bracketMatching, codeFolding, foldGutter, foldService, foldEffect, unfoldEffect, foldedRanges, indentUnit } from '@codemirror/language';
import { stex } from '@codemirror/legacy-modes/mode/stex';
import { search, searchKeymap, highlightSelectionMatches, openSearchPanel, closeSearchPanel } from '@codemirror/search';
import { tags } from '@lezer/highlight';

window.CM = {
  EditorState, StateField, StateEffect, RangeSetBuilder, EditorSelection, Transaction, Annotation, Compartment, Prec,
  EditorView, Decoration, WidgetType, ViewPlugin, MatchDecorator, keymap, drawSelection, dropCursor, highlightSpecialChars, rectangularSelection, lineNumbers, highlightActiveLineGutter,
  defaultKeymap, history, historyKeymap, undo, redo, indentWithTab,
  StreamLanguage, syntaxHighlighting, HighlightStyle, bracketMatching, codeFolding, foldGutter, foldService, foldEffect, unfoldEffect, foldedRanges, indentUnit,
  stex, search, searchKeymap, highlightSelectionMatches, openSearchPanel, closeSearchPanel, tags,
};

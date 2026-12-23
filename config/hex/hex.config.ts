import { defineHexConfig } from "@hex/commands"

// Words whose final period is part of the word, not the end of a sentence.
const abbreviation = /(?:^|[\s(])(?:e\.g|i\.e|etc|vs|mr|mrs|ms|dr|st|no|approx|[a-z])\.$/i
const listNumber = /(?:^|\n)[ \t]*\d+\.$/

export function chatPunctuation(text: string): string {
  return text
    .replace(/[‘’]/g, "'")
    .replace(/[“”]/g, '"')
    .replace(/[ \t]*—[ \t]*/g, ", ")
    .replace(/(?<![\w*])\*([^*\n]+)\*(?![\w*])/g, "$1")
    // A lone period before a space, a line break or the end. "..." and "3.5" stay.
    .replace(/(?<!\.)\.(["')\]]*)([ \t]*\n\s*|[ \t]+|\s*$)/g, (match, closing, gap, offset, whole) => {
      const before = whole.slice(0, offset + 1)
      const atEnd = offset + match.length === whole.length
      if (listNumber.test(before) || (!atEnd && abbreviation.test(before))) return match
      return closing + (atEnd ? "" : "\n")
    })
    .replace(/\n{2,}/g, "\n")
    .trim()
}

export default defineHexConfig({
  transformations: {
    "chat-punctuation": {
      name: "Chat punctuation",
      description: "Replace sentence periods with line breaks, keeping ? and !",
      transform: (text) => chatPunctuation(text),
    },
  },
})

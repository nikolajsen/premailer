# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

Premailer is a Ruby gem that processes HTML and CSS to improve email deliverability. Its primary function is to convert CSS stylesheets into inline style attributes, convert relative paths to absolute paths, and validate CSS properties against email client capabilities.

## Fork History and Customizations

**Origin**: This repository is a fork of `premailer/premailer` (github.com/premailer/premailer), originally forked by Kristoffer Hansen (khh) in 2013 to add functionality needed for Peytz Mail (codename "mercury", located in `../mercury`).

**Fork Status**: Last synced with upstream around September 2020 (commit ae21dda). Upstream has since added ~152 commits including bug fixes, Ruby version updates, and feature improvements.

**Custom Features**:

1. **Individual preservation of link and style tags** (commit f57684e, July 2013)
   - Added `:preserve_link_tags` option - preserves `<link rel=stylesheet>` tags independently
   - Added `:preserve_style_tags` option - preserves `<style>` tags independently
   - Maintains backward compatibility with existing `:preserve_styles` option (preserves both)
   - **Status**: NOT in upstream - these options do not exist in premailer/premailer
   - **Files modified**: `lib/premailer/premailer.rb`, `test/test_misc.rb`

2. **Optional removal of conditional comments** (commit f3fcc5a, August 2013)
   - Added `:remove_conditional_comments` option (default: true)
   - Only removes conditional comments when both `:remove_comments` and `:remove_conditional_comments` are true
   - Detects IE conditional comments via `Premailer.conditional_comment?(str)` helper method
   - Works with Nokogiri adapter only (hpricot was deprecated)
   - **Status**: NOT in upstream - this option does not exist in premailer/premailer
   - **Files modified**: `lib/premailer/premailer.rb`, `lib/premailer/adapter/nokogiri.rb`, `test/test_misc.rb`

3. **`inline-class` attribute** (2026)
   - Classes listed in an element's `inline-class` attribute take part in CSS rule matching during inlining, exactly as if they were in the `class` attribute
   - After inlining, the original `class` attribute is restored untouched and the `inline-class` attribute is removed from the output
   - Purpose: allows classes used purely for inlining to be stripped from the result, while keeping `class` intact for media queries in a preserved style tag (`:remove_classes` cannot be used for this, since it would also remove media-query classes)
   - Always on and backward compatible - documents without `inline-class` attributes are unaffected
   - Works with all three adapters (nokogiri, nokogiri_fast, nokogumbo)
   - **Status**: NOT in upstream
   - **Files modified**: `lib/premailer/adapter/inline_classes.rb` (new), `lib/premailer.rb`, `lib/premailer/adapter/nokogiri.rb`, `lib/premailer/adapter/nokogiri_fast.rb`, `lib/premailer/adapter/nokogumbo.rb`, `test/test_misc.rb`

**Upstream Changes Since Fork** (2020-present):
- Ruby version requirements updated (dropped 2.5, 2.6, 2.7 support)
- Nokogiri >= 1.16 now required
- Security: Changed ID generation from MD5 to SHA-256
- Bug fixes: multiline inline styles, greedy regex fixes, frozen string compatibility
- Dependencies: css_parser updated to 1.19
- New features: HTML fragment support, CSS variables instructions, improved error handling
- 152+ commits with code modernization (rubocop cleanup, safe navigation, etc.)

## Architecture

### Core Components

**Main Library** (`lib/premailer/premailer.rb`)
- `Premailer` class is the primary entry point
- Accepts HTML input as URL, local file path, or raw string
- Processes CSS into inline styles via `to_inline_css` method
- Generates plain text versions via `to_plain_text` method (from `HtmlToPlainText` module)
- Tracks CSS compatibility warnings based on `misc/client_support.yaml`

**Adapter System** (`lib/premailer/adapter.rb`)
- Supports three HTML parsing adapters: `:nokogiri` (default), `:nokogiri_fast`, `:nokogumbo`
- Auto-detects available adapter if not specified
- Switch adapters via `Premailer::Adapter.use = :adapter_name`
- Each adapter in `lib/premailer/adapter/` implements same interface

**HTML to Plain Text** (`lib/premailer/html_to_plain_text.rb`)
- Converts HTML emails to plain text format
- Included as mixin in main Premailer class

**CLI Tool** (`lib/premailer/executor.rb`, `bin/premailer`)
- Command-line interface for batch processing
- Supports piped input and file/URL inputs

### Key Constants and Patterns

- `RE_UNMERGABLE_SELECTORS`: Regex for pseudo-selectors that cannot be inlined (`:hover`, `:active`, etc.)
- `RE_RESET_SELECTORS`: Regex for email client-specific reset selectors
- `RELATED_ATTRIBUTES`: Maps CSS properties to HTML attributes (e.g., `background-color` → `bgcolor`)
- Custom `-premailer-*` CSS properties for table dimensions and layout (e.g., `-premailer-width`, `-premailer-cellpadding`)

## Development Commands

### Running Tests

Run all tests:
```bash
rake test
```

Run tests with verbose output:
```bash
ruby -Ilib:test test/test_premailer.rb -v
```

Run a single test method:
```bash
ruby -Ilib:test test/test_premailer.rb -n test_method_name
```

### Building and Installing Gem

Build the gem:
```bash
gem build premailer.gemspec
```

Install locally:
```bash
gem install premailer-*.gem
```

### Using Rake Tasks

Process a URL into inline CSS:
```bash
rake inline url=http://example.com/myfile.html output=output.html
```

Convert HTML to plain text:
```bash
rake text url=http://example.com/myfile.html output=output.txt
```

### CLI Usage

Basic usage:
```bash
premailer http://example.com/ > out.html
premailer ./public/index.html > out.html
cat input.html | premailer > out.html
```

Plain text mode:
```bash
premailer http://example.com/ --mode txt > out.txt
```

With options:
```bash
premailer input.html -b http://example.com -q src=email -r --adapter nokogiri_fast > out.html
```

## Testing

- Test framework: `minitest` (via `maxitest`)
- Test files in `test/` directory with `test_*.rb` pattern
- Test fixtures in `test/files/`
- `test/helper.rb` provides base test class `Premailer::TestCase` with webmock setup
- Tests use stubbed HTTP requests via webmock pointing to `premailer.dev` domain

## Dependencies

### Runtime
- `css_parser`: CSS parsing and manipulation
- `htmlentities`: HTML entity handling
- `addressable`: URI parsing
- HTML adapter (one of): `nokogiri`, `nokogiri_fast`, or `nokogumbo`

### Development
- `rake`: Task automation
- `maxitest`: Test framework
- `webmock`: HTTP request stubbing
- `bump`: Version management
- `yard`: Documentation generation (optional)

## Important API Patterns

**Initialization Options**
The Premailer constructor accepts extensive options (see `lib/premailer/premailer.rb:185-200` for defaults):
- `:adapter` - HTML parser to use
- `:warn_level` - CSS compatibility warning threshold (use `Premailer::Warnings::SAFE`, `POOR`, `RISKY`, or `NONE`)
- `:with_html_string` - Set to `true` when passing raw HTML string vs URL/path
- `:base_url` - Base URL for resolving relative paths
- `:css` - Array of additional CSS file paths
- `:remove_classes`, `:remove_ids`, `:remove_scripts` - Cleanup options
- `:preserve_styles` - Keep original `<style>` and `<link>` tags

**Processing Order**
Always call `to_plain_text` before `to_inline_css` if you need both outputs (see issue #201 referenced in README).

**Warning System**
Access CSS compatibility warnings via `premailer.warnings` array after processing. Each warning has `:message`, `:level`, and `:clients` keys.

---
toc: Utilities / Miscellaneous
summary: Using Markdown text.
---
# Markdown Formatting

Most text blocks in the web portal accept [Markdown formatting](https://daringfireball.net/projects/markdown/syntax).  Markdown is a markup language that is designed to be readable even when displayed in plain text, making it ideal for text that can also be viewed on the MUSH itself.

[[toc]]

## Basic Markdown

You can view the complete Markdown syntax [here](https://daringfireball.net/projects/markdown/syntax).  A few of the most common formatting options are shown below for easy reference:

`**bold text**`
`_italics text_` 
`[Link Title](http://somewhere.com)`
`![Image Alt Text](/files/pic.jpg)`  (you can also use the pretty image tag, described below)
`# Heading 1`
`## Heading 2`
`* List Item`

In addition to the basic Markdown syntax, Ares supports several custom extensions.


## Wikidot Italics

You can use slashes for italics too:

`//alternate italics//` 

## Wikidot Links

You can use wikidot style links to link to a page on the wiki:

`[[[Wiki Page Name]]]`
`[[[char:Bob]]]`

Category text will automatically be trimmed from the link title (e.g. theme:overview will simply be shown as 'Overview') but you can also specify a completely different link title:

`[[[Wiki Page Name|Display Title]]]`

Finally you can link to external pages.

`[http://somewhere Link Title]`

## Images

For a basic image, the regular markdown syntax will suffice.  Note that images live in the `game/uploads` folder.

`![Image Alt Text](/game/uploads/misc/pic.jpg)`

The image widget lets you display images with easy formatting options.

You can display images with some easy formatting options. Note that the options must come AFTER the image source, and all are optional.

`[[image misc/pic.jpg class="image-tiny image-center" url="http://google.com" title="My Picture"]]`

The image source can be either an absolute url (`https://example.com/pic.jpg`) or a local one (`folder/file.jpg`). You do not need the game/uploads part for the image widget, but it doesn't hurt to add it.

The options are:

* `class` - Your own custom class, or one for image size (`image-SOMESIZE`) and alignment (`image-SOMEALIGNMENT`). Sizes are tiny, small, medium, large, xl. Alignments are left, right, center.
* `url` - A URL to link to.
* `title` - Title / alt text.


## Tables

You can use the extended table syntax for easy tables.

`| Title 1 | Title 2 | `
`|-----    |-----    | `
`| Text    | Text    | `


## Image Gallery

You can include a gallery of images (similar to what appears on the character profile pages).  Just list the folder and filename, one per line.

`[[gallery]]`
`folder/image1.jpg`
`folder/image2.jpg`
`[[/gallery]]`

You can include all files in a folder using `folder/*`.

## Social Media

There are several social media codes to make it easy to embed playlists, videos and pinterest boards on your character profiles and wiki pages.

`[[musicplayer E5TsA6CHpII Description]]`
`[[pinterest Rreader01/agent-carter]]`
`[[spotify 37i9dQZEVXbLRQDuF5jeBp linktype]]` - linktype can be 'playlist' (default) or 'track'
`[[youtube E5TsA6CHpII]]`

## Collapsible Text

Collapsibles let you show and hide text with the click of a button.

`[[collapsible button text]]`
`Text you want to show and hide.`
`[[/collapsible]]`

## Scene, Page and Character Lists

You can include a gallery of characters, a table of scenes, or a list of wiki pages matching certain tags.

`[[chargallery navy]]`
`[[pagelist theme]]`
`[[scenelist action]]`

In all cases you can list multiple tags, separated by spaces.   

Tag names may be prefixed with a hyphen to exclude the tag.  By default, multiple tags use an "OR" operation, but you can make it an "AND" operation by including a + in front of the tag name. 

* "picon navy" would include characters with the Picon tag _or_ the Navy tag.
* "picon -navy" would include characters with the Picon tag and _not_ the Navy tag.
* "picon +navy" would include characers with the Picon tag _and_ the Navy tag.
* "picon caprica +navy" would include characters with _either_ the Picon/Caprica tags _and_ the Navy tag.

Note: Character lists include only active PCs by default. To include all characters (including idled out and NPCs), add the special "all" tag to your tags list. For example: `chargallery navy all`.

## Plot Scene List

In addition to the basic scene list, you can generate a list of scenes in a specific plot, optionally limited to a particular character.

`[[plotscenelist plot=4]]`
`[[plotscenelist plot=6 char=Ryan]]`

You can find a plot's ID number by going to the plot page and looking at the URL (e.g., http://yourgame.com/plot/6 would be ID 6).

## Category Lists

You can include a list of all pages in a particular category (defined by the part of the page name before the ':').

`[[categorylist theme]]`

## Tabs

You can include a tab view with multiple tab selections.

`[[tabview]]` 
`[[tab Title1]]` 
`Some text.`
`[[/tab]]` 
`[[tab Title2]]` 
`Some other text.`
`[[/tab]]` 
`[[/tabview]]` 

## Includes

Includes let you define a component in one place and re-use it across many other pages. See [Wiki](/help/wiki) for more details about how to use includes.

To include the contents of page "MyIncludePage" in another page:

`[[include MyIncludePage]]`

If the included page has variables defined (like `%{foo}`), specify values for each variable like so:

`[[include MyIncludePage`
`|foo=Foo Value`
`|bar=Bar value`
`]]`

In the page, `%{foo}` will be replaced with "Foo Value". Be sure to separate the parameters with "|". If the page you're including has an actual % in it, you'll need to format it as two percents (%%).

## Templates

Templates are basically starter text for a blank wiki page, so you can prompt players to fill in the necessary fields.  You can create templates for wiki pages by naming the page `template:<name>`. 

Note: Updating a template does not affect existing pages; it just gives different starter text the next time someone tries to use that template.

## Table of Contents

You can include an auto-generated table of contents with level 2 and 3 headers.  (Level 1 is excluded because it's always the page title.)

`[[toc]]`

## HTML-lite Blocks (div, span, etc.)

Even on games where HTML in markdown is disabled, you can use some HTML-lite blocks:

* div and span
* tables (table, thead, tbody, th, tr, td)
* pre

Text within the blocks are treated as markdown (except for `pre`, which is preformatted). You can add a "class" attribute to the block, but no other HTML attributes are allowed.

`[[div class="someClass"]]`
`Some markdown text`
`[[/div]]`

## Create Wiki Button

You can add a button that takes you to the "create wiki page" page, with the ability to specify optional page parameters like category and template.

`[[createwiki button=Create Colony|template=colony]]`

Separate parameters with a "|".  All parameters are optional.  Possible values include:

* Template - name of the wiki template to use. (default is 'blank')  Use just the base name of the template, not including the "template:" prefix.
* Category - a category value that will be prepended to the page name like "category:name". (default is no category)
* Button - text to put on the button. (default is "Create Page")
* Tags - Space-separated list of tags you want to add to the page.
* Class - Any extra CSS classes to add to the button.

## Disabling Extensions

If you want to disable all custom Ares markdown extensions on a page, simply add text [[disableWikiExtensions]] anywhere on the page.  That's probably only necessary on a page like this where you're trying to explain the wiki extensions.

## Files

For help using files on wiki pages, see the [Wiki Tutorial](/help/wiki).

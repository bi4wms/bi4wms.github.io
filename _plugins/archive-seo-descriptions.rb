# Give generated tag/category archive pages unique meta descriptions.
# jekyll-archives creates these pages without front matter descriptions, so
# jekyll-seo-tag otherwise falls back to the site-wide description on every one.

Jekyll::Hooks.register :pages, :pre_render do |page|
  url = page.url.to_s
  next unless url.start_with?('/tags/') || url.start_with?('/categories/')

  existing = page.data['description']
  next if existing && !existing.to_s.strip.empty?

  label = page.data['title'].to_s.strip
  label = url.split('/')[2].to_s.tr('-', ' ') if label.empty?

  if url.start_with?('/tags/')
    page.data['description'] =
      "Engineering notes tagged #{label}: open hardware, PCB design, firmware debugging, and data acquisition articles from BI4WMS LABS."
  else
    page.data['description'] =
      "Engineering articles in the #{label} category: open hardware, PCB design, firmware debugging, and data acquisition notes from BI4WMS LABS."
  end
end

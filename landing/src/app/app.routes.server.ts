import { RenderMode, ServerRoute } from '@angular/ssr';
import { BLOG_POSTS } from './features/blog/data/blog-posts.data';

export const serverRoutes: ServerRoute[] = [
  {
    path: 'blog/:slug',
    renderMode: RenderMode.Prerender,
    getPrerenderParams: async () => BLOG_POSTS.map(({ slug }) => ({ slug }))
  },
  {
    path: '**',
    renderMode: RenderMode.Prerender
  }
];

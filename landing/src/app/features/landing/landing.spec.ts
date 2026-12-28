import { provideHttpClient } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { LandingComponent } from './landing';

describe('LandingComponent', () => {
  it('keeps every navigation link pointing to an existing section', async () => {
    await TestBed.configureTestingModule({
      imports: [LandingComponent],
      providers: [provideHttpClient(), provideRouter([])]
    }).compileComponents();
    const fixture = TestBed.createComponent(LandingComponent);
    fixture.detectChanges();
    const root = fixture.nativeElement as HTMLElement;
    const links = Array.from(root.querySelectorAll('header a[href^="#"]'), (a) => a.getAttribute('href')!);
    expect(links.length).toBeGreaterThan(0);
    for (const link of links) {
      expect(root.querySelector(link), link).not.toBeNull();
    }
  });

  it('lists the menu in the same order as the page sections', async () => {
    await TestBed.configureTestingModule({
      imports: [LandingComponent],
      providers: [provideHttpClient(), provideRouter([])]
    }).compileComponents();
    const fixture = TestBed.createComponent(LandingComponent);
    fixture.detectChanges();
    const root = fixture.nativeElement as HTMLElement;
    const targets = Array.from(root.querySelectorAll('header nav a[href^="#"]'), (a) =>
      root.querySelector(a.getAttribute('href')!)!
    );
    const inPageOrder = [...targets].sort((a, b) =>
      a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1
    );
    expect(targets.map((t) => t.id)).toEqual(inPageOrder.map((t) => t.id));
  });
});

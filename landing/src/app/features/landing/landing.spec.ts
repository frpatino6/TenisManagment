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
});

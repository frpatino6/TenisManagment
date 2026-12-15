import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { HeaderComponent } from './header';
import { environment } from '../../../../environments/environment';

describe('HeaderComponent', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [HeaderComponent],
      providers: [provideRouter([])]
    }).compileComponents();
  });

  it('muestra el botón Ingresar en escritorio apuntando a environment.appUrl', () => {
    const fixture = TestBed.createComponent(HeaderComponent);
    fixture.detectChanges();
    const link: HTMLAnchorElement = fixture.nativeElement.querySelector('#login-desktop');
    expect(link.textContent?.trim()).toBe('Ingresar');
    expect(link.getAttribute('href')).toBe(environment.appUrl);
  });

  it('muestra el botón Ingresar en el menú móvil apuntando a environment.appUrl', () => {
    const fixture = TestBed.createComponent(HeaderComponent);
    fixture.componentInstance.isMenuOpen = true;
    fixture.detectChanges();
    const link: HTMLAnchorElement = fixture.nativeElement.querySelector('#login-mobile');
    expect(link.textContent?.trim()).toBe('Ingresar');
    expect(link.getAttribute('href')).toBe(environment.appUrl);
  });
});

import { provideHttpClient } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { LeadGenComponent } from './lead-gen';

describe('LeadGenComponent accessibility', () => {
  const render = async () => {
    await TestBed.configureTestingModule({
      imports: [LeadGenComponent],
      providers: [provideHttpClient()]
    }).compileComponents();
    const fixture = TestBed.createComponent(LeadGenComponent);
    fixture.detectChanges();
    return fixture;
  };

  it('offers autocomplete on every field', async () => {
    const root = (await render()).nativeElement as HTMLElement;
    const values = Array.from(root.querySelectorAll('input'), (i) => i.getAttribute('autocomplete'));
    expect(values).toEqual(['organization', 'name', 'email', 'tel']);
  });

  it('links each error to its field and announces it', async () => {
    const fixture = await render();
    fixture.componentInstance.onSubmit();
    fixture.changeDetectorRef.markForCheck();
    fixture.detectChanges();
    const root = fixture.nativeElement as HTMLElement;
    for (const input of Array.from(root.querySelectorAll('input'))) {
      const error = root.querySelector(`#${input.getAttribute('aria-describedby')}`);
      expect(input.getAttribute('aria-invalid')).toBe('true');
      expect(error?.getAttribute('role')).toBe('alert');
    }
  });
});

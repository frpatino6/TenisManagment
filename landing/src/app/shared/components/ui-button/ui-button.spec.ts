import { TestBed } from '@angular/core/testing';
import { UiButtonComponent } from './ui-button';

describe('UiButtonComponent', () => {
  const render = (inputs: Record<string, unknown>) => {
    const fixture = TestBed.createComponent(UiButtonComponent);
    for (const [name, value] of Object.entries(inputs)) fixture.componentRef.setInput(name, value);
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  };

  it('renders a single link when it has a target', () => {
    const root = render({ href: '#contact', label: 'Demo' });
    expect(root.querySelector('a')?.getAttribute('href')).toBe('#contact');
    expect(root.querySelector('button')).toBeNull();
  });

  it('renders a disabled button', () => {
    expect(render({ disabled: true }).querySelector('button')?.disabled).toBe(true);
  });
});

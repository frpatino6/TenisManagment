import { Component, Input } from '@angular/core';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'app-ui-button',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './ui-button.html',
  styleUrl: './ui-button.scss'
})
export class UiButtonComponent {
  @Input() variant: 'primary' | 'secondary' | 'outline' | 'ghost' = 'primary';
  @Input() label: string = '';
  @Input() type: 'button' | 'submit' | 'reset' = 'button';
  @Input() fullWidth: boolean = false;
  @Input() href: string | null = null;
  @Input() disabled: boolean = false;

  get classes(): string {
    const base = 'inline-block text-center px-6 py-2.5 rounded-lg font-semibold transition-all duration-300 transform hover:-translate-y-0.5 focus:outline-none focus:ring-2 focus:ring-offset-2 disabled:opacity-50 disabled:cursor-not-allowed ';
    const variants = {
      primary: 'bg-green-700 text-white hover:bg-green-800 focus:ring-green-500 shadow-lg shadow-green-600/40',
      secondary: 'bg-tenis-blue text-white hover:bg-blue-500 focus:ring-blue-400 shadow-lg shadow-blue-500/30',
      outline: 'border-2 border-tenis-green text-tenis-green hover:bg-tenis-green/10 focus:ring-green-400',
      ghost: 'text-gray-600 hover:text-tenis-green hover:bg-gray-50'
    };
    return base + (this.fullWidth ? 'w-full ' : '') + variants[this.variant];
  }
}

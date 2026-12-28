import { Component, ElementRef, HostListener, ViewChild } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterLink } from '@angular/router';
import { environment } from '../../../../environments/environment';
import { UiButtonComponent } from '../../../shared/components/ui-button/ui-button';

@Component({
  selector: 'app-header',
  standalone: true,
  imports: [CommonModule, RouterLink, UiButtonComponent],
  templateUrl: './header.html',
  styleUrl: './header.scss'
})
export class HeaderComponent {
  readonly appUrl = environment.appUrl;
  isMenuOpen = false;
  @ViewChild('menuButton') private menuButton?: ElementRef<HTMLButtonElement>;

  @HostListener('document:keydown.escape')
  closeMenu() {
    if (!this.isMenuOpen) return;
    this.isMenuOpen = false;
    this.menuButton?.nativeElement.focus();
  }

  toggleMenu() {
    this.isMenuOpen = !this.isMenuOpen;
  }
}

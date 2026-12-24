import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
  type ButtonHTMLAttributes,
  type HTMLAttributes,
  type KeyboardEvent,
  type ReactNode,
} from 'react';

export type ZylvaniThemeMode = 'dark' | 'light';
export type ZylvaniTone = 'neutral' | 'success' | 'warn' | 'error' | 'info';

export interface ZylvaniProviderProps {
  theme?: ZylvaniThemeMode;
  applyToDocument?: boolean;
  className?: string;
  children: ReactNode;
}

export function ZylvaniProvider({
  theme = 'dark',
  applyToDocument = false,
  className,
  children,
}: ZylvaniProviderProps) {
  useEffect(() => {
    if (applyToDocument && typeof document !== 'undefined') {
      document.documentElement.setAttribute('data-theme', theme);
    }
  }, [applyToDocument, theme]);

  return (
    <div
      data-theme={theme}
      className={className ? `zv-root ${className}` : 'zv-root'}
    >
      {children}
    </div>
  );
}

export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'secondary' | 'ghost' | 'danger';
  size?: 'sm' | 'md' | 'lg';
  loading?: boolean;
}

export function Button({
  variant = 'primary',
  size = 'md',
  loading = false,
  disabled,
  className,
  children,
  ...rest
}: ButtonProps) {
  const classes = [
    'zv-btn',
    `zv-btn--${variant}`,
    `zv-btn--${size}`,
    className,
  ]
    .filter(Boolean)
    .join(' ');
  return (
    <button
      type="button"
      {...rest}
      disabled={disabled || loading}
      aria-busy={loading || undefined}
      className={classes}
    >
      {loading ? 'Loading…' : children}
    </button>
  );
}

export interface SurfaceCardProps extends HTMLAttributes<HTMLDivElement> {
  variant?: 'default' | 'bento' | 'raised';
}

export function SurfaceCard({
  variant = 'default',
  className,
  children,
  ...rest
}: SurfaceCardProps) {
  const classes = [
    'zv-card',
    variant !== 'default' ? `zv-card--${variant}` : '',
    className,
  ]
    .filter(Boolean)
    .join(' ');
  return (
    <div {...rest} className={classes}>
      {children}
    </div>
  );
}

export interface StatusPillProps extends HTMLAttributes<HTMLSpanElement> {
  tone?: ZylvaniTone;
  label: string;
}

export function StatusPill({
  tone = 'neutral',
  label,
  className,
  ...rest
}: StatusPillProps) {
  const classes = [
    'zv-pill',
    tone !== 'neutral' ? `zv-tone--${tone}` : '',
    className,
  ]
    .filter(Boolean)
    .join(' ');
  return (
    <span {...rest} className={classes}>
      <span className="zv-pill-dot" aria-hidden="true" />
      {label}
    </span>
  );
}

export interface BadgeProps extends HTMLAttributes<HTMLSpanElement> {
  tone?: ZylvaniTone;
  children: ReactNode;
}

export function Badge({
  tone = 'neutral',
  className,
  children,
  ...rest
}: BadgeProps) {
  const classes = [
    'zv-badge',
    tone !== 'neutral' ? `zv-tone--${tone}` : '',
    className,
  ]
    .filter(Boolean)
    .join(' ');
  return (
    <span {...rest} className={classes}>
      {children}
    </span>
  );
}

export interface SegmentedOption<T extends string> {
  value: T;
  label: string;
  disabled?: boolean;
}

export interface SegmentedControlProps<T extends string> {
  options: readonly SegmentedOption<T>[];
  value: T;
  onChange: (value: T) => void;
  ariaLabel?: string;
  className?: string;
}

export function SegmentedControl<T extends string>({
  options,
  value,
  onChange,
  ariaLabel = 'Options',
  className,
}: SegmentedControlProps<T>) {
  const handleKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
    const enabled = options.filter((o) => !o.disabled);
    if (enabled.length === 0) return;
    const currentIdx = enabled.findIndex((o) => o.value === value);
    if (event.key === 'ArrowRight') {
      event.preventDefault();
      onChange(enabled[(currentIdx + 1) % enabled.length].value);
    } else if (event.key === 'ArrowLeft') {
      event.preventDefault();
      onChange(
        enabled[(currentIdx - 1 + enabled.length) % enabled.length].value,
      );
    } else if (event.key === 'Home') {
      event.preventDefault();
      onChange(enabled[0].value);
    } else if (event.key === 'End') {
      event.preventDefault();
      onChange(enabled[enabled.length - 1].value);
    }
  };

  return (
    <div
      role="tablist"
      aria-label={ariaLabel}
      onKeyDown={handleKeyDown}
      className={className ? `zv-segmented ${className}` : 'zv-segmented'}
    >
      {options.map((opt) => {
        const selected = opt.value === value;
        return (
          <button
            key={opt.value}
            type="button"
            role="tab"
            aria-selected={selected}
            disabled={opt.disabled}
            tabIndex={selected ? 0 : -1}
            className="zv-seg-item"
            onClick={() => onChange(opt.value)}
          >
            {opt.label}
          </button>
        );
      })}
    </div>
  );
}

export interface ModalDialogProps {
  open: boolean;
  onClose: () => void;
  title?: string;
  subtitle?: string;
  footer?: ReactNode;
  children: ReactNode;
}

const FOCUSABLE_SELECTOR = [
  'a[href]',
  'area[href]',
  'button:not([disabled])',
  'input:not([disabled]):not([type="hidden"])',
  'select:not([disabled])',
  'textarea:not([disabled])',
  'iframe',
  'audio[controls]',
  'video[controls]',
  '[contenteditable="true"]',
  '[tabindex]:not([tabindex="-1"])',
].join(',');

/** Returns the tabbable elements inside the given root, in DOM order. */
function getFocusableElements(root: HTMLElement): HTMLElement[] {
  return Array.from(root.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR)).filter(
    (el) =>
      el.tabIndex >= 0 &&
      !el.hasAttribute('hidden') &&
      el.getAttribute('aria-hidden') !== 'true' &&
      el.closest('[inert]') === null,
  );
}

/**
 * Modal dialog with Escape / backdrop dismissal and keyboard focus management.
 *
 * While open, focus moves into the dialog (the first focusable element, or the
 * dialog itself when it has none), Tab and Shift+Tab cycle within the dialog's
 * focusable elements, and closing (Escape, backdrop press, or the close
 * button) returns focus to the element that was focused before the dialog
 * opened.
 */
export function ModalDialog({
  open,
  onClose,
  title,
  subtitle,
  footer,
  children,
}: ModalDialogProps) {
  const dialogRef = useRef<HTMLDivElement | null>(null);
  const previouslyFocusedRef = useRef<HTMLElement | null>(null);
  const onCloseRef = useRef(onClose);
  onCloseRef.current = onClose;

  useEffect(() => {
    if (!open || typeof window === 'undefined') return;
    const onKey = (e: globalThis.KeyboardEvent) => {
      if (e.key === 'Escape') {
        onCloseRef.current();
        return;
      }
      if (e.key !== 'Tab') return;
      const dialog = dialogRef.current;
      if (!dialog) return;
      const focusable = getFocusableElements(dialog);
      const active = document.activeElement as HTMLElement | null;
      if (focusable.length === 0) {
        e.preventDefault();
        dialog.focus();
        return;
      }
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      const inside = active !== null && dialog.contains(active);
      if (e.shiftKey) {
        if (!inside || active === first || active === dialog) {
          e.preventDefault();
          last.focus();
        }
      } else if (!inside || active === last) {
        e.preventDefault();
        first.focus();
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  // Move focus into the dialog on open and restore it on close/unmount.
  useEffect(() => {
    if (!open) return;
    const active = document.activeElement;
    previouslyFocusedRef.current =
      active instanceof HTMLElement && active !== document.body ? active : null;
    const dialog = dialogRef.current;
    if (dialog && !dialog.contains(document.activeElement)) {
      const [first] = getFocusableElements(dialog);
      (first ?? dialog).focus();
    }
    return () => {
      const previous = previouslyFocusedRef.current;
      previouslyFocusedRef.current = null;
      if (previous && previous.isConnected) {
        previous.focus();
      }
    };
  }, [open]);

  if (!open) return null;

  return (
    <div
      className="zv-modal-backdrop"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) {
          // Keep focus where it is so it can be restored to the opener.
          e.preventDefault();
          onClose();
        }
      }}
    >
      <div
        ref={dialogRef}
        role="dialog"
        aria-modal="true"
        aria-label={title ?? 'Dialog'}
        tabIndex={-1}
        className="zv-modal"
      >
        {(title || subtitle) && (
          <div className="zv-modal-header">
            <div>
              {title && (
                <h2 style={{ margin: 0, fontSize: 16, fontWeight: 600 }}>
                  {title}
                </h2>
              )}
              {subtitle && (
                <p
                  style={{
                    margin: '4px 0 0',
                    fontSize: 13,
                    color: 'var(--fg-muted)',
                  }}
                >
                  {subtitle}
                </p>
              )}
            </div>
            <button
              type="button"
              className="zv-icon-btn"
              aria-label="Close dialog"
              onClick={onClose}
            >
              ×
            </button>
          </div>
        )}
        <div className="zv-modal-body">{children}</div>
        {footer && <div className="zv-modal-footer">{footer}</div>}
      </div>
    </div>
  );
}

export interface ToastItem {
  id: string;
  title: string;
  description?: string;
  tone?: ZylvaniTone;
  durationMs?: number;
}

interface ToastContextValue {
  toasts: readonly ToastItem[];
  showToast: (toast: Omit<ToastItem, 'id'>) => string;
  dismissToast: (id: string) => void;
}

const ToastContext = createContext<ToastContextValue | null>(null);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const showToast = useCallback(
    (toast: Omit<ToastItem, 'id'>) => {
      const id = `zv-toast-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
      setToasts((prev) => [...prev, { ...toast, id }]);
      const duration = toast.durationMs ?? 4000;
      if (duration > 0) {
        setTimeout(() => dismissToast(id), duration);
      }
      return id;
    },
    [dismissToast],
  );

  return (
    <ToastContext.Provider value={{ toasts, showToast, dismissToast }}>
      {children}
      <div
        className="zv-toast-region"
        role="region"
        aria-label="Notifications"
        aria-live="polite"
      >
        {toasts.map((t) => (
          <div
            key={t.id}
            className={
              t.tone && t.tone !== 'neutral'
                ? `zv-toast zv-tone--${t.tone}`
                : 'zv-toast'
            }
          >
            <div>
              <div style={{ fontWeight: 600, fontSize: 13 }}>{t.title}</div>
              {t.description && (
                <div
                  style={{
                    fontSize: 12,
                    color: 'var(--fg-muted)',
                    marginTop: 2,
                  }}
                >
                  {t.description}
                </div>
              )}
            </div>
            <button
              type="button"
              className="zv-icon-btn"
              aria-label="Dismiss notification"
              onClick={() => dismissToast(t.id)}
            >
              ×
            </button>
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}

export function useToast(): ToastContextValue {
  const ctx = useContext(ToastContext);
  if (!ctx) {
    throw new Error('useToast must be used inside a <ToastProvider>');
  }
  return ctx;
}

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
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

export function ModalDialog({
  open,
  onClose,
  title,
  subtitle,
  footer,
  children,
}: ModalDialogProps) {
  useEffect(() => {
    if (!open || typeof window === 'undefined') return;
    const onKey = (e: globalThis.KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div
      className="zv-modal-backdrop"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label={title ?? 'Dialog'}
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

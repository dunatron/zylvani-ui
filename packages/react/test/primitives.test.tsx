import { useState } from 'react';
import { act, render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';

import {
  Badge,
  Button,
  ModalDialog,
  SegmentedControl,
  StatusPill,
  SurfaceCard,
  ToastProvider,
  ZylvaniProvider,
  useToast,
  type SegmentedOption,
  type ToastItem,
} from '../src';

describe('ZylvaniProvider', () => {
  it('defaults to the dark theme on the zv-root wrapper', () => {
    render(
      <ZylvaniProvider>
        <span>child</span>
      </ZylvaniProvider>,
    );
    const root = screen.getByText('child').parentElement!;
    expect(root).toHaveClass('zv-root');
    expect(root).toHaveAttribute('data-theme', 'dark');
    expect(document.documentElement).not.toHaveAttribute('data-theme');
  });

  it('applies the light theme and merges a custom className', () => {
    render(
      <ZylvaniProvider theme="light" className="app-shell">
        <span>child</span>
      </ZylvaniProvider>,
    );
    const root = screen.getByText('child').parentElement!;
    expect(root).toHaveAttribute('data-theme', 'light');
    expect(root.className).toBe('zv-root app-shell');
  });

  it('writes data-theme to the document element when applyToDocument is set', () => {
    const { rerender } = render(
      <ZylvaniProvider theme="light" applyToDocument>
        <span>child</span>
      </ZylvaniProvider>,
    );
    expect(document.documentElement).toHaveAttribute('data-theme', 'light');
    rerender(
      <ZylvaniProvider theme="dark" applyToDocument>
        <span>child</span>
      </ZylvaniProvider>,
    );
    expect(document.documentElement).toHaveAttribute('data-theme', 'dark');
    expect(screen.getByText('child').parentElement).toHaveAttribute(
      'data-theme',
      'dark',
    );
  });
});

describe('Button', () => {
  it('renders a non-submit button with primary/md defaults', () => {
    render(<Button>Save</Button>);
    const button = screen.getByRole('button', { name: 'Save' });
    expect(button).toHaveAttribute('type', 'button');
    expect(button).toHaveClass('zv-btn', 'zv-btn--primary', 'zv-btn--md');
    expect(button).toBeEnabled();
    expect(button).not.toHaveAttribute('aria-busy');
  });

  it('applies variant, size, and extra class names', () => {
    render(
      <Button variant="danger" size="lg" className="wide">
        Delete
      </Button>,
    );
    expect(screen.getByRole('button', { name: 'Delete' })).toHaveClass(
      'zv-btn--danger',
      'zv-btn--lg',
      'wide',
    );
  });

  it('fires onClick on pointer click and keyboard activation', async () => {
    const user = userEvent.setup();
    const onClick = vi.fn();
    render(<Button onClick={onClick}>Go</Button>);
    await user.click(screen.getByRole('button', { name: 'Go' }));
    expect(onClick).toHaveBeenCalledTimes(1);
    screen.getByRole('button', { name: 'Go' }).focus();
    await user.keyboard('{Enter}');
    await user.keyboard(' ');
    expect(onClick).toHaveBeenCalledTimes(3);
  });

  it('does not fire onClick when disabled', async () => {
    const user = userEvent.setup();
    const onClick = vi.fn();
    render(
      <Button disabled onClick={onClick}>
        Go
      </Button>,
    );
    const button = screen.getByRole('button', { name: 'Go' });
    expect(button).toBeDisabled();
    await user.click(button);
    expect(onClick).not.toHaveBeenCalled();
  });

  it('shows Loading…, marks aria-busy, and blocks clicks while loading', async () => {
    const user = userEvent.setup();
    const onClick = vi.fn();
    render(
      <Button loading onClick={onClick}>
        Save
      </Button>,
    );
    const button = screen.getByRole('button', { name: 'Loading…' });
    expect(button).toBeDisabled();
    expect(button).toHaveAttribute('aria-busy', 'true');
    expect(screen.queryByText('Save')).not.toBeInTheDocument();
    await user.click(button);
    expect(onClick).not.toHaveBeenCalled();
  });

  it('lets callers override the default type and forwards native attributes', () => {
    render(
      <Button type="submit" name="intent" aria-label="Submit form">
        Submit
      </Button>,
    );
    const button = screen.getByRole('button', { name: 'Submit form' });
    expect(button).toHaveAttribute('type', 'submit');
    expect(button).toHaveAttribute('name', 'intent');
  });
});

describe('SurfaceCard', () => {
  it('renders the default card without a variant modifier', () => {
    render(<SurfaceCard data-testid="card">Body</SurfaceCard>);
    const card = screen.getByTestId('card');
    expect(card.className).toBe('zv-card');
    expect(card).toHaveTextContent('Body');
  });

  it.each(['bento', 'raised'] as const)(
    'adds the %s variant class',
    (variant) => {
      render(
        <SurfaceCard variant={variant} className="extra" data-testid="card" />,
      );
      expect(screen.getByTestId('card').className).toBe(
        `zv-card zv-card--${variant} extra`,
      );
    },
  );
});

describe('StatusPill', () => {
  it('renders the label with a decorative dot and neutral tone by default', () => {
    const { container } = render(<StatusPill label="Healthy" />);
    const pill = container.querySelector('.zv-pill')!;
    expect(pill).toHaveTextContent('Healthy');
    expect(pill.className).toBe('zv-pill');
    const dot = pill.querySelector('.zv-pill-dot')!;
    expect(dot).toHaveAttribute('aria-hidden', 'true');
  });

  it.each(['success', 'warn', 'error', 'info'] as const)(
    'adds the %s tone class',
    (tone) => {
      const { container } = render(<StatusPill tone={tone} label={tone} />);
      expect(container.querySelector('.zv-pill')).toHaveClass(
        `zv-tone--${tone}`,
      );
    },
  );
});

describe('Badge', () => {
  it('renders children and forwards attributes', () => {
    render(
      <Badge title="count" data-testid="badge">
        12
      </Badge>,
    );
    const badge = screen.getByTestId('badge');
    expect(badge).toHaveTextContent('12');
    expect(badge).toHaveAttribute('title', 'count');
    expect(badge.className).toBe('zv-badge');
  });

  it('adds a tone class for non-neutral tones', () => {
    render(
      <Badge tone="error" data-testid="badge">
        Failed
      </Badge>,
    );
    expect(screen.getByTestId('badge')).toHaveClass(
      'zv-badge',
      'zv-tone--error',
    );
  });
});

type Range = 'day' | 'week' | 'month' | 'year';
const rangeOptions: readonly SegmentedOption<Range>[] = [
  { value: 'day', label: 'Day' },
  { value: 'week', label: 'Week', disabled: true },
  { value: 'month', label: 'Month' },
  { value: 'year', label: 'Year' },
];

function ControlledSegmented({
  initial = 'day',
  onChange,
}: {
  initial?: Range;
  onChange?: (value: Range) => void;
}) {
  const [value, setValue] = useState<Range>(initial);
  return (
    <SegmentedControl
      options={rangeOptions}
      value={value}
      ariaLabel="Time range"
      onChange={(next) => {
        onChange?.(next);
        setValue(next);
      }}
    />
  );
}

describe('SegmentedControl', () => {
  it('exposes a labelled tablist with the selected tab marked', () => {
    render(<ControlledSegmented initial="month" />);
    const list = screen.getByRole('tablist', { name: 'Time range' });
    const tabs = within(list).getAllByRole('tab');
    expect(tabs.map((t) => t.textContent)).toEqual([
      'Day',
      'Week',
      'Month',
      'Year',
    ]);
    expect(screen.getByRole('tab', { name: 'Month' })).toHaveAttribute(
      'aria-selected',
      'true',
    );
    expect(screen.getByRole('tab', { name: 'Month' })).toHaveAttribute(
      'tabindex',
      '0',
    );
    expect(screen.getByRole('tab', { name: 'Day' })).toHaveAttribute(
      'tabindex',
      '-1',
    );
    expect(screen.getByRole('tab', { name: 'Week' })).toBeDisabled();
  });

  it('selects an option on click and ignores disabled options', async () => {
    const user = userEvent.setup();
    const onChange = vi.fn();
    render(<ControlledSegmented onChange={onChange} />);
    await user.click(screen.getByRole('tab', { name: 'Year' }));
    expect(onChange).toHaveBeenLastCalledWith('year');
    expect(screen.getByRole('tab', { name: 'Year' })).toHaveAttribute(
      'aria-selected',
      'true',
    );
    onChange.mockClear();
    await user.click(screen.getByRole('tab', { name: 'Week' }));
    expect(onChange).not.toHaveBeenCalled();
  });

  it('moves selection with arrow keys, skipping disabled options and wrapping', async () => {
    const user = userEvent.setup();
    const onChange = vi.fn();
    render(<ControlledSegmented onChange={onChange} />);
    screen.getByRole('tab', { name: 'Day' }).focus();

    await user.keyboard('{ArrowRight}');
    expect(onChange).toHaveBeenLastCalledWith('month');
    await user.keyboard('{ArrowRight}');
    expect(onChange).toHaveBeenLastCalledWith('year');
    await user.keyboard('{ArrowRight}');
    expect(onChange).toHaveBeenLastCalledWith('day');
    await user.keyboard('{ArrowLeft}');
    expect(onChange).toHaveBeenLastCalledWith('year');
  });

  it('jumps to the first and last enabled option with Home and End', async () => {
    const user = userEvent.setup();
    const onChange = vi.fn();
    render(<ControlledSegmented initial="month" onChange={onChange} />);
    screen.getByRole('tab', { name: 'Month' }).focus();
    await user.keyboard('{End}');
    expect(onChange).toHaveBeenLastCalledWith('year');
    await user.keyboard('{Home}');
    expect(onChange).toHaveBeenLastCalledWith('day');
  });

  it('does nothing on arrow keys when every option is disabled', async () => {
    const user = userEvent.setup();
    const onChange = vi.fn();
    render(
      <SegmentedControl
        options={[
          { value: 'a', label: 'A', disabled: true },
          { value: 'b', label: 'B', disabled: true },
        ]}
        value="a"
        onChange={onChange}
      />,
    );
    screen.getByRole('tablist').focus();
    await user.keyboard('{ArrowRight}{ArrowLeft}{Home}{End}');
    expect(onChange).not.toHaveBeenCalled();
    expect(screen.getByRole('tablist')).toHaveAttribute(
      'aria-label',
      'Options',
    );
  });
});

function ModalHarness({ onClose }: { onClose: () => void }) {
  const [open, setOpen] = useState(false);
  const close = () => {
    onClose();
    setOpen(false);
  };
  return (
    <>
      <button type="button" onClick={() => setOpen(true)}>
        Open
      </button>
      <ModalDialog
        open={open}
        onClose={close}
        title="Delete project"
        subtitle="This cannot be undone"
        footer={<Button variant="danger">Delete</Button>}
      >
        <p>Modal body</p>
      </ModalDialog>
    </>
  );
}

describe('ModalDialog', () => {
  it('renders nothing while closed', () => {
    render(
      <ModalDialog open={false} onClose={() => {}} title="Hidden">
        Body
      </ModalDialog>,
    );
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  it('renders an aria-modal dialog labelled by its title, with subtitle and footer', () => {
    render(
      <ModalDialog
        open
        onClose={() => {}}
        title="Delete project"
        subtitle="This cannot be undone"
        footer={<Button>OK</Button>}
      >
        <p>Modal body</p>
      </ModalDialog>,
    );
    const dialog = screen.getByRole('dialog', { name: 'Delete project' });
    expect(dialog).toHaveAttribute('aria-modal', 'true');
    expect(
      within(dialog).getByText('This cannot be undone'),
    ).toBeInTheDocument();
    expect(within(dialog).getByText('Modal body')).toBeInTheDocument();
    expect(
      within(dialog).getByRole('button', { name: 'OK' }),
    ).toBeInTheDocument();
    expect(
      within(dialog).getByRole('button', { name: 'Close dialog' }),
    ).toBeInTheDocument();
  });

  it('falls back to the Dialog label and omits the header without a title', () => {
    render(
      <ModalDialog open onClose={() => {}}>
        <p>Modal body</p>
      </ModalDialog>,
    );
    expect(screen.getByRole('dialog', { name: 'Dialog' })).toBeInTheDocument();
    expect(
      screen.queryByRole('button', { name: 'Close dialog' }),
    ).not.toBeInTheDocument();
  });

  it('opens from a trigger and closes with the close button', async () => {
    const user = userEvent.setup();
    const onClose = vi.fn();
    render(<ModalHarness onClose={onClose} />);
    await user.click(screen.getByRole('button', { name: 'Open' }));
    expect(screen.getByRole('dialog')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Close dialog' }));
    expect(onClose).toHaveBeenCalledTimes(1);
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
  });

  it('closes on Escape and stops listening once closed', async () => {
    const user = userEvent.setup();
    const onClose = vi.fn();
    render(<ModalHarness onClose={onClose} />);
    await user.click(screen.getByRole('button', { name: 'Open' }));
    await user.keyboard('{Escape}');
    expect(onClose).toHaveBeenCalledTimes(1);
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    await user.keyboard('{Escape}');
    expect(onClose).toHaveBeenCalledTimes(1);
  });

  it('closes when the backdrop is pressed but not when the dialog itself is pressed', async () => {
    const user = userEvent.setup();
    const onClose = vi.fn();
    const { container } = render(
      <ModalDialog open onClose={onClose} title="Settings">
        <p>Modal body</p>
      </ModalDialog>,
    );
    await user.click(screen.getByText('Modal body'));
    expect(onClose).not.toHaveBeenCalled();
    const backdrop = container.querySelector('.zv-modal-backdrop')!;
    await user.pointer({ target: backdrop, keys: '[MouseLeft]' });
    expect(onClose).toHaveBeenCalledTimes(1);
  });
});

describe('ModalDialog focus management', () => {
  it('moves focus to the first focusable element when opened', async () => {
    const user = userEvent.setup();
    render(<ModalHarness onClose={() => {}} />);
    const trigger = screen.getByRole('button', { name: 'Open' });
    await user.click(trigger);
    expect(screen.getByRole('button', { name: 'Close dialog' })).toHaveFocus();
  });

  it('focuses the dialog itself when it has no focusable elements', () => {
    render(
      <ModalDialog open onClose={() => {}}>
        <p>Modal body</p>
      </ModalDialog>,
    );
    expect(screen.getByRole('dialog')).toHaveFocus();
  });

  it('keeps focus on the dialog when tabbing with no focusable elements', async () => {
    const user = userEvent.setup();
    render(
      <ModalDialog open onClose={() => {}}>
        <p>Modal body</p>
      </ModalDialog>,
    );
    await user.tab();
    expect(screen.getByRole('dialog')).toHaveFocus();
    await user.tab({ shift: true });
    expect(screen.getByRole('dialog')).toHaveFocus();
  });

  it('wraps Tab from the last focusable element back to the first', async () => {
    const user = userEvent.setup();
    render(<ModalHarness onClose={() => {}} />);
    await user.click(screen.getByRole('button', { name: 'Open' }));
    const dialog = screen.getByRole('dialog');
    const close = within(dialog).getByRole('button', { name: 'Close dialog' });
    const del = within(dialog).getByRole('button', { name: 'Delete' });
    expect(close).toHaveFocus();
    await user.tab();
    expect(del).toHaveFocus();
    await user.tab();
    expect(close).toHaveFocus();
    expect(screen.getByRole('button', { name: 'Open' })).not.toHaveFocus();
  });

  it('wraps Shift+Tab from the first focusable element to the last', async () => {
    const user = userEvent.setup();
    render(<ModalHarness onClose={() => {}} />);
    await user.click(screen.getByRole('button', { name: 'Open' }));
    const dialog = screen.getByRole('dialog');
    const close = within(dialog).getByRole('button', { name: 'Close dialog' });
    const del = within(dialog).getByRole('button', { name: 'Delete' });
    expect(close).toHaveFocus();
    await user.tab({ shift: true });
    expect(del).toHaveFocus();
    await user.tab({ shift: true });
    expect(close).toHaveFocus();
  });

  it('pulls focus back into the dialog if it escapes', async () => {
    const user = userEvent.setup();
    render(
      <>
        <ModalHarness onClose={() => {}} />
        <button type="button">Outside</button>
      </>,
    );
    await user.click(screen.getByRole('button', { name: 'Open' }));
    const dialog = screen.getByRole('dialog');
    screen.getByRole('button', { name: 'Outside' }).focus();
    await user.tab();
    expect(
      within(dialog).getByRole('button', { name: 'Close dialog' }),
    ).toHaveFocus();
    screen.getByRole('button', { name: 'Outside' }).focus();
    await user.tab({ shift: true });
    expect(within(dialog).getByRole('button', { name: 'Delete' })).toHaveFocus();
  });

  it('restores focus to the trigger after closing with Escape', async () => {
    const user = userEvent.setup();
    const onClose = vi.fn();
    render(<ModalHarness onClose={onClose} />);
    const trigger = screen.getByRole('button', { name: 'Open' });
    await user.click(trigger);
    await user.keyboard('{Escape}');
    expect(onClose).toHaveBeenCalledTimes(1);
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(trigger).toHaveFocus();
  });

  it('restores focus to the trigger after closing with the close button', async () => {
    const user = userEvent.setup();
    render(<ModalHarness onClose={() => {}} />);
    const trigger = screen.getByRole('button', { name: 'Open' });
    await user.click(trigger);
    await user.click(screen.getByRole('button', { name: 'Close dialog' }));
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(trigger).toHaveFocus();
  });

  it('restores focus to the trigger after closing with a backdrop press', async () => {
    const user = userEvent.setup();
    const { container } = render(<ModalHarness onClose={() => {}} />);
    const trigger = screen.getByRole('button', { name: 'Open' });
    await user.click(trigger);
    const backdrop = container.querySelector('.zv-modal-backdrop')!;
    await user.pointer({ target: backdrop, keys: '[MouseLeft]' });
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(trigger).toHaveFocus();
  });

  it('restores focus to the previously focused element when unmounted while open', () => {
    function UnmountHarness({ mounted }: { mounted: boolean }) {
      return (
        <>
          <button type="button">Trigger</button>
          {mounted && (
            <ModalDialog open onClose={() => {}} title="Unmount me">
              <button type="button">Inside</button>
            </ModalDialog>
          )}
        </>
      );
    }
    const { rerender } = render(<UnmountHarness mounted={false} />);
    const trigger = screen.getByRole('button', { name: 'Trigger' });
    trigger.focus();
    rerender(<UnmountHarness mounted />);
    expect(screen.getByRole('button', { name: 'Close dialog' })).toHaveFocus();
    rerender(<UnmountHarness mounted={false} />);
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument();
    expect(trigger).toHaveFocus();
  });
});

function ToastControls({ toast }: { toast: Omit<ToastItem, 'id'> }) {
  const { showToast, dismissToast, toasts } = useToast();
  const [lastId, setLastId] = useState<string | null>(null);
  return (
    <div>
      <button type="button" onClick={() => setLastId(showToast(toast))}>
        Show
      </button>
      <button type="button" onClick={() => lastId && dismissToast(lastId)}>
        Dismiss last
      </button>
      <output data-testid="count">{toasts.length}</output>
    </div>
  );
}

describe('ToastProvider', () => {
  it('renders an empty polite live region', () => {
    render(
      <ToastProvider>
        <span>app</span>
      </ToastProvider>,
    );
    const region = screen.getByRole('region', { name: 'Notifications' });
    expect(region).toHaveAttribute('aria-live', 'polite');
    expect(region).toBeEmptyDOMElement();
  });

  it('throws a helpful error when useToast is used outside the provider', () => {
    const spy = vi.spyOn(console, 'error').mockImplementation(() => {});
    expect(() => render(<ToastControls toast={{ title: 'x' }} />)).toThrow(
      'useToast must be used inside a <ToastProvider>',
    );
    spy.mockRestore();
  });

  it('enqueues toasts with title, description, and tone, and dismisses by button', async () => {
    const user = userEvent.setup();
    render(
      <ToastProvider>
        <ToastControls
          toast={{
            title: 'Saved',
            description: 'Changes are live',
            tone: 'success',
            durationMs: 0,
          }}
        />
      </ToastProvider>,
    );
    await user.click(screen.getByRole('button', { name: 'Show' }));
    await user.click(screen.getByRole('button', { name: 'Show' }));
    const region = screen.getByRole('region', { name: 'Notifications' });
    expect(screen.getByTestId('count')).toHaveTextContent('2');
    const toasts = region.querySelectorAll('.zv-toast');
    expect(toasts).toHaveLength(2);
    expect(toasts[0]).toHaveClass('zv-tone--success');
    expect(within(region).getAllByText('Changes are live')).toHaveLength(2);

    const dismissButtons = within(region).getAllByRole('button', {
      name: 'Dismiss notification',
    });
    await user.click(dismissButtons[0]);
    expect(region.querySelectorAll('.zv-toast')).toHaveLength(1);
    expect(screen.getByTestId('count')).toHaveTextContent('1');
  });

  it('dismisses a toast programmatically by the id returned from showToast', async () => {
    const user = userEvent.setup();
    render(
      <ToastProvider>
        <ToastControls toast={{ title: 'Queued', durationMs: 0 }} />
      </ToastProvider>,
    );
    await user.click(screen.getByRole('button', { name: 'Show' }));
    expect(screen.getByText('Queued')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Dismiss last' }));
    expect(screen.queryByText('Queued')).not.toBeInTheDocument();
  });

  it('auto-dismisses after the default 4000 ms', () => {
    vi.useFakeTimers();
    try {
      render(
        <ToastProvider>
          <ToastControls toast={{ title: 'Temporary' }} />
        </ToastProvider>,
      );
      act(() => {
        screen.getByRole('button', { name: 'Show' }).click();
      });
      expect(screen.getByText('Temporary')).toBeInTheDocument();
      act(() => {
        vi.advanceTimersByTime(3999);
      });
      expect(screen.getByText('Temporary')).toBeInTheDocument();
      act(() => {
        vi.advanceTimersByTime(1);
      });
      expect(screen.queryByText('Temporary')).not.toBeInTheDocument();
    } finally {
      vi.useRealTimers();
    }
  });

  it('keeps sticky toasts (durationMs 0) after time passes', () => {
    vi.useFakeTimers();
    try {
      render(
        <ToastProvider>
          <ToastControls toast={{ title: 'Sticky', durationMs: 0 }} />
        </ToastProvider>,
      );
      act(() => {
        screen.getByRole('button', { name: 'Show' }).click();
      });
      act(() => {
        vi.advanceTimersByTime(60_000);
      });
      expect(screen.getByText('Sticky')).toBeInTheDocument();
    } finally {
      vi.useRealTimers();
    }
  });
});

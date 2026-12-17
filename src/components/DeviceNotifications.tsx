import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { Bell, Check, CheckCheck, X } from 'lucide-react';
import { deviceIdentity, supabase } from '../lib/supabase';

type DeviceNotification = {
  id: string;
  device_id: string;
  request_id: string;
  status: 'APPROVED' | 'REJECTED';
  target_name: string;
  sender_name: string;
  note: string;
  created_at: string;
  read_at: string | null;
};

export function DeviceNotifications() {
  const [items, setItems] = useState<DeviceNotification[]>([]);
  const [open, setOpen] = useState(false);
  const [latestAlert, setLatestAlert] = useState<DeviceNotification | null>(null);

  const load = useCallback(async () => {
    if (!supabase) return;
    const { data, error } = await supabase
      .from('device_notifications')
      .select('*')
      .eq('device_id', deviceIdentity.id)
      .order('created_at', { ascending: false })
      .limit(40);
    if (!error && data) setItems(data as DeviceNotification[]);
  }, []);

  useEffect(() => {
    if (!supabase) return;
    void load();
    const timer = window.setInterval(() => {
      if (document.visibilityState === 'visible') void load();
    }, 6000);
    const onFocus = () => void load();
    window.addEventListener('focus', onFocus);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener('focus', onFocus);
    };
  }, [load]);

  const unreadCount = useMemo(() => items.filter((item) => !item.read_at).length, [items]);

  const markRead = useCallback(async (item: DeviceNotification) => {
    if (item.read_at || !supabase) return;
    const readAt = new Date().toISOString();
    const { error } = await supabase
      .from('device_notifications')
      .update({ read_at: readAt })
      .eq('id', item.id);
    if (!error) {
      setItems((current) => current.map((row) => row.id === item.id ? { ...row, read_at: readAt } : row));
    }
  }, []);

  useEffect(() => {
    if (!items.length) return;
    const newest = items[0];
    if (!newest.read_at && !open) {
      setLatestAlert((current) => current?.id === newest.id ? current : newest);
    }
  }, [items, open]);

  if (!supabase) return null;

  return (
    <>
      {latestAlert && !open && (
        <div className="fixed bottom-20 right-4 z-[70] w-[min(22rem,calc(100vw-2rem))] rounded-xl border border-amber-300 bg-white p-3 shadow-xl">
          <div className="flex items-start gap-2">
            <Bell className="mt-0.5 h-5 w-5 shrink-0 text-amber-700" />
            <div className="min-w-0 flex-1">
              <p className="text-sm font-bold text-stone-900">
                {latestAlert.status === 'APPROVED' ? 'Đề xuất đã được duyệt' : 'Đề xuất chưa được duyệt'}
              </p>
              <p className="mt-1 text-xs leading-relaxed text-stone-700">
                {latestAlert.target_name || 'Thông tin thành viên'} · {latestAlert.status === 'APPROVED' ? 'Đã chấp thuận' : 'Đã từ chối'}
              </p>
              <button type="button" onClick={() => { setOpen(true); setLatestAlert(null); }} className="mt-2 text-xs font-bold text-red-800 underline">
                Xem thông báo
              </button>
            </div>
            <button type="button" aria-label="Đóng thông báo" onClick={() => setLatestAlert(null)} className="rounded p-1 text-stone-500 hover:bg-stone-100">
              <X size={16} />
            </button>
          </div>
        </div>
      )}

      {open && (
        <section className="fixed bottom-20 right-4 z-[70] flex max-h-[min(70vh,34rem)] w-[min(23rem,calc(100vw-2rem))] flex-col overflow-hidden rounded-2xl border border-stone-200 bg-white shadow-2xl">
          <header className="flex items-center justify-between border-b border-stone-100 bg-amber-50 px-4 py-3">
            <div>
              <h2 className="text-sm font-extrabold text-stone-900">Thông báo của thiết bị này</h2>
              <p className="text-[11px] text-stone-600">{unreadCount ? unreadCount + ' thông báo chưa đọc' : 'Đã xem hết thông báo'}</p>
            </div>
            <button type="button" aria-label="Đóng" onClick={() => setOpen(false)} className="rounded-lg p-2 text-stone-600 hover:bg-amber-100">
              <X size={18} />
            </button>
          </header>
          <div className="overflow-y-auto">
            {items.length === 0 ? (
              <p className="p-5 text-center text-sm text-stone-500">Chưa có thông báo nào.</p>
            ) : items.map((item) => (
              <article key={item.id} className={`border-b border-stone-100 p-3 ${item.read_at ? 'bg-white' : 'bg-amber-50/70'}`}>
                <div className="flex items-start gap-2">
                  {item.status === 'APPROVED'
                    ? <Check className="mt-0.5 h-5 w-5 shrink-0 text-emerald-700" />
                    : <X className="mt-0.5 h-5 w-5 shrink-0 text-rose-700" />}
                  <div className="min-w-0 flex-1">
                    <p className="text-sm font-bold text-stone-900">
                      {item.status === 'APPROVED' ? 'Đề xuất đã được duyệt' : 'Đề xuất bị từ chối'}
                    </p>
                    <p className="mt-1 text-xs leading-relaxed text-stone-700">
                      Hồ sơ: <strong>{item.target_name || 'Thành viên'}</strong>
                    </p>
                    {item.note && <p className="mt-1 text-xs text-stone-600">Ghi chú của bạn: {item.note}</p>}
                    <p className="mt-1 text-[10px] text-stone-400">{new Date(item.created_at).toLocaleString('vi-VN')}</p>
                  </div>
                  {!item.read_at && (
                    <button type="button" title="Đánh dấu đã đọc" onClick={() => void markRead(item)} className="rounded-lg p-1.5 text-stone-500 hover:bg-stone-100">
                      <CheckCheck size={16} />
                    </button>
                  )}
                </div>
              </article>
            ))}
          </div>
        </section>
      )}

      <button
        type="button"
        aria-label="Mở thông báo"
        onClick={() => { setOpen((value) => !value); setLatestAlert(null); }}
        className="fixed bottom-4 right-4 z-[65] flex h-12 w-12 items-center justify-center rounded-full bg-red-900 text-white shadow-xl ring-2 ring-white transition hover:bg-red-800"
      >
        <Bell size={21} />
        {unreadCount > 0 && <span className="absolute -right-1 -top-1 flex h-5 min-w-5 items-center justify-center rounded-full bg-amber-400 px-1 text-[10px] font-extrabold text-red-950">{unreadCount > 9 ? '9+' : unreadCount}</span>}
      </button>
    </>
  );
}

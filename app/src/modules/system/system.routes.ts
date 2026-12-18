import { FastifyInstance } from 'fastify';
import { getMediaSettings } from '../admin/system-settings.service.js';

/* ------------------------------------------------------------------ */
/* مسیرهای عمومی سیستم — فاز ۱۵                                        */
/* GET /system/public-config → محدودیت‌های رسانه برای اعتبارسنجی سمت   */
/* کاربر (حجم ویدئو از تنظیمات مدیر سایت).                             */
/* ------------------------------------------------------------------ */

export async function registerSystemRoutes(app: FastifyInstance): Promise<void> {
  app.get('/system/public-config', { config: { rateLimit: { max: 60, timeWindow: '1 minute' } } }, async () => {
    const media = await getMediaSettings();
    return { success: true, data: { videoMaxMb: media.videoMaxMb } };
  });
}

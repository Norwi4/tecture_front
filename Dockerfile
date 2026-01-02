# Стадия сборки
FROM node:20-alpine AS builder

# Установка рабочей директории
WORKDIR /app

# Копирование файлов зависимостей
COPY package.json package-lock.json ./

# Установка зависимостей
RUN npm ci

# Копирование исходного кода
COPY . .

# Создание папки public, если её нет (для Next.js standalone режима)
RUN mkdir -p public

# Сборка приложения
RUN npm run build

# Стадия запуска
FROM node:20-alpine AS runner

WORKDIR /app

# Установка переменных окружения
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1

# Создание непривилегированного пользователя
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Копирование необходимых файлов из стадии сборки
# Копируем standalone и static файлы
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

# Копируем public папку (она была создана в builder стадии, даже если пустая)
COPY --from=builder --chown=nextjs:nodejs /app/public ./public

# Переключение на непривилегированного пользователя
USER nextjs

# Открытие порта
EXPOSE 3000

ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

# Запуск приложения
CMD ["node", "server.js"]

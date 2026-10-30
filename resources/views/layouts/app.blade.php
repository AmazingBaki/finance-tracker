<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Finance Tracker') — Учет финансов</title>
    <!-- Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    colors: {
                        canvas: '#0D0F12',
                        card: '#161920',
                        cardHover: '#1C2029',
                        surfaceElevated: '#1D212A',
                        borderSubtle: '#232730',
                        borderFocus: '#00A389',
                        emeraldBrand: '#00A389',
                        emeraldHover: '#008A74',
                        dangerRed: '#EF4444',
                        inkMuted: '#8F96A3',
                    }
                }
            }
        }
    </script>
    <!-- Alpine.js -->
    <script defer src="https://cdn.jsdelivr.net/npm/alpinejs@3.x.x/dist/cdn.min.js"></script>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <style>
        body {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
            background-color: #0D0F12;
            color: #FFFFFF;
        }
    </style>
</head>
<body class="bg-canvas text-white min-h-screen flex flex-col antialiased">
    <!-- Navbar -->
    <header class="bg-card border-b border-borderSubtle sticky top-0 z-40">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between">
            <div class="flex items-center space-x-6">
                <a href="{{ route('dashboard') }}" class="flex items-center space-x-2.5 text-white font-bold text-lg tracking-tight">
                    <span class="w-8 h-8 rounded-lg bg-emeraldBrand flex items-center justify-center text-white">
                        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8c-1.657 0-3 .895-3 2s1.343 2 3 2 3 .895 3 2-1.343 2-3 2m0-8c1.11 0 2.08.402 2.599 1M12 8V7m0 1v8m0 0v1m0-1c-1.11 0-2.08-.402-2.599-1M21 12a9 9 0 11-18 0 9 9 0 0118 0z" />
                        </svg>
                    </span>
                    <span>Finance<span class="text-emeraldBrand">Tracker</span></span>
                </a>
                @auth
                <nav class="hidden md:flex items-center space-x-1.5">
                    <a href="{{ route('dashboard') }}" class="px-3.5 py-1.5 rounded-lg text-sm font-medium transition {{ request()->routeIs('dashboard') ? 'bg-surfaceElevated text-emeraldBrand border border-borderSubtle' : 'text-inkMuted hover:text-white hover:bg-cardHover' }}">
                        Операции
                    </a>
                    <a href="{{ route('accounts.index') }}" class="px-3.5 py-1.5 rounded-lg text-sm font-medium transition {{ request()->routeIs('accounts.*') ? 'bg-surfaceElevated text-emeraldBrand border border-borderSubtle' : 'text-inkMuted hover:text-white hover:bg-cardHover' }}">
                        Счета
                    </a>
                    @if(auth()->user()->is_admin)
                    <a href="{{ route('admin.index') }}" class="px-3.5 py-1.5 rounded-lg text-sm font-medium transition {{ request()->is('admin*') ? 'bg-surfaceElevated text-emeraldBrand border border-borderSubtle' : 'text-inkMuted hover:text-white hover:bg-cardHover' }}">
                        Администрирование
                    </a>
                    @endif
                </nav>
                @endauth
            </div>

            <div class="flex items-center space-x-4">
                @auth
                <div class="flex items-center space-x-3">
                    <div class="text-right hidden sm:block">
                        <div class="text-sm font-semibold text-white flex items-center justify-end gap-1.5">
                            {{ auth()->user()->name }}
                            @if(auth()->user()->is_admin)
                            <span class="px-1.5 py-0.5 text-[10px] uppercase font-bold tracking-wider bg-emeraldBrand/15 text-emeraldBrand rounded border border-emeraldBrand/30">Админ</span>
                            @endif
                        </div>
                        <div class="text-xs text-inkMuted">{{ auth()->user()->email }}</div>
                    </div>
                    <form method="POST" action="{{ route('logout') }}">
                        @csrf
                        <button type="submit" class="px-3 py-1.5 text-xs font-semibold text-inkMuted hover:text-white bg-surfaceElevated hover:bg-cardHover rounded-lg transition border border-borderSubtle">
                            Выйти
                        </button>
                    </form>
                </div>
                @else
                <div class="flex items-center space-x-3">
                    <a href="{{ route('login') }}" class="text-sm font-medium text-inkMuted hover:text-white transition">Войти</a>
                    <a href="{{ route('register') }}" class="px-4 py-2 text-sm font-semibold bg-emeraldBrand hover:bg-emeraldHover text-white rounded-lg transition">Регистрация</a>
                </div>
                @endauth
            </div>
        </div>
    </header>

    <!-- Content -->
    <main class="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-6">
        @if(session('success'))
        <div class="mb-5 p-4 rounded-xl bg-card border border-emeraldBrand/40 text-emeraldBrand flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <svg class="w-5 h-5 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7" />
                </svg>
                <span class="text-sm font-medium text-white">{{ session('success') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-inkMuted hover:text-white transition">✕</button>
        </div>
        @endif

        @if(session('error'))
        <div class="mb-5 p-4 rounded-xl bg-card border border-dangerRed/40 text-dangerRed flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <svg class="w-5 h-5 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12" />
                </svg>
                <span class="text-sm font-medium text-white">{{ session('error') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-inkMuted hover:text-white transition">✕</button>
        </div>
        @endif

        @if(session('duplicate_warning'))
        <div class="mb-5 p-4 rounded-xl bg-card border border-amber-500/40 text-amber-400 flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <svg class="w-5 h-5 flex-shrink-0 text-amber-400" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
                </svg>
                <span class="text-sm font-medium text-white">{{ session('duplicate_warning') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-inkMuted hover:text-white transition">✕</button>
        </div>
        @endif

        @yield('content')
    </main>

    <!-- Footer -->
    <footer class="bg-card border-t border-borderSubtle text-center py-4 text-xs text-inkMuted">
        Finance Tracker &bull; Учет личных финансов
    </footer>
</body>
</html>


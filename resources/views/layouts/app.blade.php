<!DOCTYPE html>
<html lang="ru">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Finance Tracker') - Учет финансов</title>
    <!-- Tailwind CSS -->
    <script src="https://cdn.tailwindcss.com"></script>
    <!-- Alpine.js -->
    <script defer src="https://cdn.jsdelivr.net/npm/alpinejs@3.x.x/dist/cdn.min.js"></script>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap" rel="stylesheet">
    <style>
        body { font-family: 'Inter', sans-serif; }
    </style>
</head>
<body class="bg-slate-900 text-slate-100 min-h-screen flex flex-col">
    <!-- Navbar -->
    <header class="bg-slate-800/90 border-b border-slate-700/60 sticky top-0 z-40 backdrop-blur">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between">
            <div class="flex items-center space-x-6">
                <a href="{{ route('dashboard') }}" class="flex items-center space-x-2 text-emerald-400 font-bold text-xl tracking-tight">
                    <span class="text-2xl">💰</span>
                    <span>Finance<span class="text-white">Tracker</span></span>
                </a>
                @auth
                <nav class="hidden md:flex space-x-2">
                    <a href="{{ route('dashboard') }}" class="px-3 py-1.5 rounded-lg text-sm font-medium transition {{ request()->routeIs('dashboard') ? 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/30' : 'text-slate-300 hover:text-white hover:bg-slate-700/50' }}">
                        📊 Дашборд и Затраты
                    </a>
                    <a href="{{ route('accounts.index') }}" class="px-3 py-1.5 rounded-lg text-sm font-medium transition {{ request()->routeIs('accounts.*') ? 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/30' : 'text-slate-300 hover:text-white hover:bg-slate-700/50' }}">
                        💳 Счета
                    </a>
                    @if(auth()->user()->is_admin)
                    <a href="{{ route('admin.index') }}" class="px-3 py-1.5 rounded-lg text-sm font-medium transition {{ request()->is('admin*') ? 'bg-indigo-500/20 text-indigo-300 border border-indigo-500/30' : 'text-indigo-400 hover:text-indigo-200 hover:bg-indigo-500/10' }}">
                        🛡️ Админ-панель
                    </a>
                    @endif
                </nav>
                @endauth
            </div>

            <div class="flex items-center space-x-4">
                @auth
                <div class="flex items-center space-x-3">
                    <div class="text-right hidden sm:block">
                        <div class="text-sm font-medium text-white flex items-center gap-1.5">
                            {{ auth()->user()->name }}
                            @if(auth()->user()->is_admin)
                            <span class="px-1.5 py-0.5 text-xs bg-indigo-500/20 text-indigo-300 border border-indigo-500/30 rounded font-semibold">Админ</span>
                            @endif
                        </div>
                        <div class="text-xs text-slate-400">{{ auth()->user()->email }}</div>
                    </div>
                    <form method="POST" action="{{ route('logout') }}">
                        @csrf
                        <button type="submit" class="px-3 py-1.5 text-xs font-medium text-slate-300 hover:text-white bg-slate-700/80 hover:bg-slate-600 rounded-lg transition border border-slate-600/50">
                            Выйти
                        </button>
                    </form>
                </div>
                @else
                <div class="flex items-center space-x-3">
                    <a href="{{ route('login') }}" class="text-sm font-medium text-slate-300 hover:text-white transition">Войти</a>
                    <a href="{{ route('register') }}" class="px-3.5 py-1.5 text-sm font-medium bg-emerald-500 hover:bg-emerald-400 text-slate-950 font-semibold rounded-lg transition">Регистрация</a>
                </div>
                @endauth
            </div>
        </div>
    </header>

    <!-- Content -->
    <main class="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-6">
        @if(session('success'))
        <div class="mb-5 p-4 rounded-xl bg-emerald-500/15 border border-emerald-500/30 text-emerald-300 flex items-center justify-between">
            <div class="flex items-center gap-2">
                <span>✅</span>
                <span>{{ session('success') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-emerald-400 hover:text-emerald-200">✕</button>
        </div>
        @endif

        @if(session('error'))
        <div class="mb-5 p-4 rounded-xl bg-rose-500/15 border border-rose-500/30 text-rose-300 flex items-center justify-between">
            <div class="flex items-center gap-2">
                <span>❌</span>
                <span>{{ session('error') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-rose-400 hover:text-rose-200">✕</button>
        </div>
        @endif

        @if(session('duplicate_warning'))
        <div class="mb-5 p-4 rounded-xl bg-amber-500/15 border border-amber-500/40 text-amber-300 flex items-center justify-between">
            <div class="flex items-center gap-2">
                <span class="text-xl">⚠️</span>
                <span>{{ session('duplicate_warning') }}</span>
            </div>
            <button onclick="this.parentElement.remove()" class="text-amber-400 hover:text-amber-200">✕</button>
        </div>
        @endif

        @yield('content')
    </main>

    <!-- Footer -->
    <footer class="bg-slate-900 border-t border-slate-800 text-center py-4 text-xs text-slate-500">
        Finance Tracker &copy; {{ date('Y') }} &bull; Учет личных финансов
    </footer>
</body>
</html>


package;

/**
 * Logs the REASON when the game dies without a Haxe exception (CrashRecovery cannot see those).
 * Everything goes to crash_native.txt next to the .exe:
 *  - NATIVE CRASH: exception code (0xC0000005 = access violation, ...), the address, and the DLL/exe the crash happened in
 *    (nvoglv64.dll / atioglxx.dll / ig*.dll = GPU driver, the game exe = engine code) plus a stack of up to 40 frames.
 *  - [HANG]: if the main thread does not finish a frame for 2 s while a song plays, it samples where the main thread is
 *    stuck (2 s, 3 s, 4 s) so a freeze that never ends still leaves a trace. Lines right after pausing or leaving a song are harmless.
 *  - "exit() called": the process went through a normal exit path (so it was NOT a crash or an outside kill).
 * Windows only, other targets: does nothing. Call install() once from the main thread, heartbeat() once per frame while a song plays.
 */
#if (cpp && windows)
@:cppFileCode('
#include <windows.h>
#include <stdio.h>
#include <time.h>

static volatile LONG hxBeat = 0;
static HANDLE hxMainThread = NULL;

static void hxLogModule(FILE* f, void* addr)
{
	HMODULE mod = NULL;
	char name[MAX_PATH];
	name[0] = 0;
	if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)addr, &mod) && mod)
	{
		GetModuleFileNameA(mod, name, MAX_PATH);
		fprintf(f, "  %p  %s + 0x%llx\\n", addr, name, (unsigned long long)((char*)addr - (char*)mod));
	}
	else
		fprintf(f, "  %p  (unknown module)\\n", addr);
}

static LONG WINAPI hxCrashFilter(EXCEPTION_POINTERS* ep)
{
	FILE* f = fopen("crash_native.txt", "a");
	if (f)
	{
		time_t t = time(NULL);
		fprintf(f, "=== NATIVE CRASH %s", ctime(&t));
		EXCEPTION_RECORD* er = ep->ExceptionRecord;
		fprintf(f, "Exception code: 0x%08lX\\n", (unsigned long)er->ExceptionCode);
		if (er->ExceptionCode == EXCEPTION_ACCESS_VIOLATION && er->NumberParameters >= 2)
			fprintf(f, "Access violation: %s address %p\\n", er->ExceptionInformation[0] == 0 ? "reading" : (er->ExceptionInformation[0] == 1 ? "writing" : "executing"), (void*)er->ExceptionInformation[1]);
		fprintf(f, "Happened in:\\n");
		hxLogModule(f, er->ExceptionAddress);
		void* frames[40];
		ULONG n = RtlCaptureStackBackTrace(0, 40, frames, NULL);
		fprintf(f, "Stack (%lu frames):\\n", (unsigned long)n);
		for (ULONG i = 0; i < n; i++)
			hxLogModule(f, frames[i]);
		fprintf(f, "\\n");
		fclose(f);
	}
	return EXCEPTION_CONTINUE_SEARCH;
}

static void hxExitLog()
{
	FILE* f = fopen("crash_native.txt", "a");
	if (f)
	{
		time_t t = time(NULL);
		fprintf(f, "exit() called (normal exit path) %s", ctime(&t));
		fclose(f);
	}
}

static DWORD WINAPI hxWatchdog(LPVOID param)
{
	LONG last = -1;
	int stuckMs = 0;
	for (;;)
	{
		Sleep(250);
		LONG now = hxBeat;
		if (now == 0) continue;
		if (now != last)
		{
			last = now;
			stuckMs = 0;
			continue;
		}
		stuckMs += 250;
		if (stuckMs >= 2000 && stuckMs <= 4000 && (stuckMs % 1000) == 0)
		{
			void* rip = NULL;
			SuspendThread(hxMainThread);
			CONTEXT ctx;
			ZeroMemory(&ctx, sizeof(ctx));
			ctx.ContextFlags = CONTEXT_CONTROL;
			if (GetThreadContext(hxMainThread, &ctx))
			{
#ifdef _WIN64
				rip = (void*)ctx.Rip;
#else
				rip = (void*)ctx.Eip;
#endif
			}
			ResumeThread(hxMainThread);
			FILE* f = fopen("crash_native.txt", "a");
			if (f)
			{
				time_t t = time(NULL);
				fprintf(f, "[HANG] no frame finished for %d ms, main thread was in: (at %s", stuckMs, ctime(&t));
				hxLogModule(f, rip);
				fclose(f);
			}
		}
	}
	return 0;
}

static void hxInstall()
{
	static bool done = false;
	if (done) return;
	done = true;
	SetUnhandledExceptionFilter(hxCrashFilter);
	atexit(hxExitLog);
	DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &hxMainThread, THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE, 0);
	CreateThread(NULL, 0, hxWatchdog, NULL, 0, NULL);
}
')
#end
class NativeCrashLog
{
	public static function install():Void
	{
		#if (cpp && windows)
		untyped __cpp__('hxInstall()');
		#end
	}

	// not inline on purpose: the C++ counter lives in this class' own .cpp file
	public static function heartbeat():Void
	{
		#if (cpp && windows)
		untyped __cpp__('InterlockedIncrement(&hxBeat)');
		#end
	}
}

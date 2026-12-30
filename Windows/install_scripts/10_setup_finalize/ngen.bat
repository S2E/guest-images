:: Compiles the .NET assemblies that are installed, for all versions of the .NET
:: Framework. Otherwise, .NET compiles them each time that a program loads them.
:: Some assemblies need a version that is not installed. ngen.exe prints an
:: error for these. The last line must be "All compilation targets are up to
:: date".

@echo off
for %%f in (Framework Framework64) do (
    for /d %%v in (%SystemRoot%\Microsoft.NET\%%f\v*) do (
        if exist %%v\ngen.exe (
            echo ==^> Compiling .NET assemblies with %%v
            %%v\ngen.exe update
            %%v\ngen.exe executeQueuedItems
        )
    )
)

:: The echo state also applies to the script that calls this one
@echo on

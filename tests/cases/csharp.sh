# C# HttpClient guide.
. /cases/lib.sh
trust_ca
G=/code/csharp-httpclient-proxy-configuration
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
echo "VERSION .NET SDK $(dotnet --version)"
mk() { # <dir> : new console project with the given Program.cs on stdin
  mkdir -p /tmp/c/$1; cd /tmp/c/$1
  cat > Program.cs
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net10.0</TargetFramework><ImplicitUsings>enable</ImplicitUsings></PropertyGroup></Project>\n' > $1.csproj
}
build() { cd /tmp/c/$1; dotnet build -o /tmp/c/bin/$1 >/tmp/c/$1.build 2>&1 || { echo "FAIL: build $1"; tail -20 /tmp/c/$1.build; FAILS=$((FAILS+1)); }; }
run() { echo "dotnet /tmp/c/bin/$1/$1.dll"; }
mk main < $G/csharp-1.txt; build main
expect "block 1: HTTP proxy" "^$PROXY_IP" "$(run main)"
# block 2 replaces the proxy variable of block 1
{ echo 'using System.Net;'; cat $G/csharp-2.txt; sed -n '/^var handler/,$p' $G/csharp-1.txt; } | mk socks; build socks
expect "block 2: SOCKS5 WebProxy" "^$PROXY_IP" "$(run socks)"
cat <<'CS' | mk err
using System.Net;
var proxy = new WebProxy(new Uri(args[0])) { Credentials = new NetworkCredential("testuser", args[1]) };
using var client = new HttpClient(new SocketsHttpHandler { Proxy = proxy, ConnectTimeout = TimeSpan.FromSeconds(10) }) { Timeout = TimeSpan.FromSeconds(15) };
try {
    var r = await client.GetAsync(args[2]);
    Console.WriteLine($"{(int)r.StatusCode} {r.ReasonPhrase}");
} catch (Exception e) {
    for (Exception? x = e; x != null; x = x.InnerException) Console.WriteLine($"{x.GetType().Name}: {x.Message}");
}
CS
build err
cat <<'CS' | mk def
Console.WriteLine(await new HttpClient { Timeout = TimeSpan.FromSeconds(15) }.GetStringAsync("https://api.ipify.org"));
CS
build def
sed -e 's/FromSeconds(10)/FromSeconds(60)/' -e 's/FromSeconds(15)/FromSeconds(5)/' /tmp/c/err/Program.cs | mk tmo; build tmo
E="$(run err)"; T=https://api.ipify.org
show "wrong password, https" "$E http://proxy.example.com:8080 nope $T"
show "wrong password, plain http" "$E http://proxy.example.com:8080 nope http://example.com"
show "wrong port" "$E http://proxy.example.com:8081 testpass $T"
show "wrong scheme: https proxy url" "$E https://proxy.example.com:8080 testpass $T"
show "wrong scheme: http url, socks port" "$E http://proxy.example.com:1080 testpass $T"
show "wrong scheme: socks url, http port" "$E socks5://proxy.example.com:8080 testpass $T"
show "HttpClient.Timeout elapses" "$(run tmo) socks5://proxy.example.com:8080 testpass $T"
show "socks wrong password" "$E socks5://proxy.example.com:1080 nope $T"
show "socks wrong port" "$E socks5://proxy.example.com:8081 testpass $T"
show "socks5, name only the proxy knows" "$E socks5://proxy.example.com:1080 testpass https://echo.test"
expect "HTTPS_PROXY with credentials, no code" "^$PROXY_IP" "HTTPS_PROXY=$HTTP_URL $(run def)"
expect "ALL_PROXY fallback" "^$PROXY_IP" "ALL_PROXY=$HTTP_URL $(run def)"
show "no variables on Linux: direct (fails on this isolated network)" "$(run def) 2>&1 | grep -m2 -E 'Exception'"
# factory block: needs a package, restored from nuget.org through the test proxy
mkdir -p /tmp/c/factory; cd /tmp/c/factory
V=10.0.0; [ "${LATEST:-0}" != 1 ] || V='*'
printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net10.0</TargetFramework><ImplicitUsings>enable</ImplicitUsings></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.Extensions.Http" Version="%s" /><PackageReference Include="Microsoft.Extensions.Hosting" Version="%s" /></ItemGroup></Project>\n' "$V" "$V" > factory.csproj
{ cat <<'CS'
using System.Net;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
var proxy = new WebProxy(new Uri("http://proxy.example.com:8080")) { Credentials = new NetworkCredential("testuser", "testpass") };
var builder = Host.CreateApplicationBuilder();
CS
cat $G/csharp-3.txt
cat <<'CS'
var f = builder.Build().Services.GetRequiredService<IHttpClientFactory>();
Console.WriteLine(await f.CreateClient("proxied").GetStringAsync("https://api.ipify.org"));
CS
} > Program.cs
export HTTPS_PROXY=$HTTP_URL; build factory; unset HTTPS_PROXY
expect "block 3: IHttpClientFactory (packages restored through the proxy)" "^$PROXY_IP" "$(run factory) 2>/dev/null | tail -1"
done_case

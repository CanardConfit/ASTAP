unit unit_download; {download v2026. See example https://wiki.lazarus.freepascal.org/fphttpclient}

interface
uses
  classes, forms,
  fphttpclient,
  openssl,
  sysutils,
  opensslsockets; {in case of compile problems, temporary copy from fpc source the opensslsockets.pp and fpopenssl.pp from /home/h/fpc/packages/openssl/src to hnsky directory}

function download_file(url, filename: string): boolean;//download file
function get_http(url: string): string; //get webpage in string

implementation
uses unit_stack;


function get_http(url: string): string;
var
  Client: TFPHttpClient;
begin
  result := ''; //for early exit
  Client := TFPHttpClient.Create(nil);
  try
    try
      Client.AllowRedirect := true;   // Allow redirections
      Client.ConnectTimeout := 10000; // msec
      Client.IOTimeout := 180000;     // msec. Alternative Vizier servers take a very long time
      Client.AddHeader('User-Agent', 'Mozilla/5.0 (compatible; ASTAP)');
      result := Client.Get(url);
      if result = '' then             // a read timeout also ends up here without an exception
        memo2_message('Empty response, status ' + IntToStr(Client.ResponseStatusCode) +
                      '. Server too slow or no data for this query.');
    except
      on E: Exception do
        memo2_message('Internet error: ' + E.Message + ', status ' + IntToStr(Client.ResponseStatusCode));
    end;
  finally
    Client.Free;
  end;
end;


function download_file(url, filename: string): boolean; {download file}
var
  Client: TFPHttpClient;
  FS: TStream;
begin
  result := true;
  Client := TFPHttpClient.Create(nil);
  try
    try
      FS := TFileStream.Create(Filename, fmCreate or fmOpenWrite);
      try
        Client.AllowRedirect := true; // Allow redirections
        Client.ConnectTimeout := 10000; // msec
        Client.IOTimeout      := 15000; // msec
        Client.Get(url, FS);
      finally
        FS.Free;
      end;
    except
      result := false;
      if FileExists(filename) then
        DeleteFile(filename); // remove incomplete file on failure
    end;
  finally
    Client.Free;
  end;
end;

end.

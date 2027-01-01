unit unit_online_gaia;

{Copyright (C) 2017-2023 by Han Kleijn, www.hnsky.org
 email: han.k.. at...hnsky.org

This Source Code Form is subject to the terms of the Mozilla Public
License, v. 2.0. If a copy of the MPL was not distributed with this
file, You can obtain one at https://mozilla.org/MPL/2.0/.   }

{$mode delphi}
interface

uses
  Classes, SysUtils,strutils,forms,math,astap_main,unit_download,unit_star_align,unit_stack;

function read_stars_online(telescope_ra,telescope_dec,search_field, magli: double): boolean;{read star from star database}
function online_source: integer;//ESA archive 2026-12. The source selected in tab settings. 0 is Vizier (Gaia DR3), 3 is ESA archive Gaia DR3, 4 is ESA archive Gaia DR4
function online_database_outdated: boolean;//ESA archive 2026-12. True if the stars in memory are from an other source than the one selected now
function read_stars_esa(ra,dec,radius,box_width,box_height,magli: double; magn_column: string; max_rows,release: integer; out stars: Tstar_list; out nr_unsuited: integer): boolean;//ESA archive 2026-12. Read stars from the ESA Gaia archive
function esa_table_to_html(ra,dec,radius: double; release: integer; filename: string): boolean;//ESA archive 2026-12. Write a table of the Gaia stars around a position to a HTML file
procedure convert_magnitudes(passband : string); //convert gaia magnitude to a new magnitude
function transform_gaia(filter : string; magG,magBP,magRP: double; gaia_release: integer):double;//transformation of Gaia magnitudes. DR4 transformation 2026-12, gaia_release is 3 or 4
function bp_minus_g_from_g_rp(g_rp : double; out bp_g : double) : boolean;//DR4 transformation 2026-12. Estimate BP-G from G-RP
function compute_magnitudeGaiaDR4(sort_type : integer; magG, magBP, magRP : double; bp_rp_bad : boolean; out magn : double; out b_r10 : integer) : boolean;//DR4 transformation 2026-12
procedure report_one_star_magnitudes(ra,dec : double; out b,v,r,i,sg,sr,si,g,bp,rp :double;out source_id:int64); //report the database magnitudes for a specfic position. Not efficient but simple

var
  online_database : Tstar_list;//The output. Filled with ra,dec,magn
  gaia_ra: double=0;
  gaia_dec: double=0;
  gaia_magn_limit : double=0;
  reported_star_code : double=0; //DR4 selection 2026-12-31. Code of the star reported by report_one_star_magnitudes. Zero if suited for photometry
  online_gaia_release : integer=3; //DR4 transformation 2026-12. Gaia release of the stars in online_database, 3 or 4

implementation

uses
  fphttpclient {for EncodeURLElement}, unit_star_database {for the PHOT_ codes}, unit_astrometric_solving; {ESA archive 2026-12, two units added}

var
  online_passband : string=''; //DR4 transformation 2026-12. Passband of the magnitudes in online_database[5]. Not the same as database_passband_active, since that one is also set by a local database
  loaded_source   : integer=-1; //ESA archive 2026-12. Source of the stars in online_database, see online_source


function bp_minus_g_from_g_rp(g_rp : double; out bp_g : double) : boolean;//DR4 transformation 2026-12. Estimate BP-G from G-RP
{An estimate for solving only, NOT for photometry. It is not used by transform_gaia, so also not by the photometric calibration. ESA archive 2026-12, comment added}
{Fitted on Gaia DR4, clean stars with G 8..17. The same table as in the program Gaia_DR4_to_1476. Linear interpolation, clamped at the ends of the table}
const
  GRP_X : array[0..21] of double = (-0.3,-0.2,-0.1,0.0,0.1,0.2,0.3,0.4,0.5,0.6,0.7,0.8,0.9,1.0,1.1,1.2,1.3,1.4,1.5,1.6,1.7,1.8);
  BPG_Y : array[0..21] of double = (-0.17,-0.11,-0.05,-0.00,0.05,0.11,0.18,0.26,0.33,0.41,0.52,0.63,0.78,0.94,1.14,1.39,1.72,2.17,2.79,3.69,4.70,5.77);
var
  i : integer;
begin
  bp_g:=0;
  result:=((g_rp>=-0.5) and (g_rp<=2.5)); {valid range}
  if result=false then exit;

  if g_rp<=GRP_X[0] then bp_g:=BPG_Y[0]
  else
  if g_rp>=GRP_X[high(GRP_X)] then bp_g:=BPG_Y[high(BPG_Y)]
  else
  begin
    i:=0;
    while g_rp>GRP_X[i+1] do inc(i);{find the interval. Stops always since g_rp is smaller then the last value}
    bp_g:=BPG_Y[i]+(BPG_Y[i+1]-BPG_Y[i])*(g_rp-GRP_X[i])/(GRP_X[i+1]-GRP_X[i]);
  end;
end;


function compute_magnitudeGaiaDR4(sort_type : integer; magG, magBP, magRP : double; bp_rp_bad : boolean; out magn : double; out b_r10 : integer) : boolean;//DR4 transformation 2026-12
{Transformation of Gaia DR4 magnitudes. For Gaia DR4 only, the DR3 relations are not valid for DR4 and vice versa since the passbands differ per release.}
{Source: Gaia DR4 documentation 5.5.1, table 5.3 (coefficients) and table 5.5 (valid ranges)}
{https://gea.esac.esa.int/archive/documentation/GDR4/Data_processing/chap_cu5pho/cu5pho_sec_photSystem/cu5pho_ssec_photRelations.html}
{sort_type: 0,7 = Gaia BP, 1,2 = Johnson V, 3 = Johnson-Cousins R, 4 = Johnson B, 5 = Gaia RP, 6 = Cousins Ic}
{magG=0, magBP=0 or magRP=0 means not available. bp_rp_bad: BP and RP flagged by DPAC.}
{magn: the result in magnitudes as a double, so not multiplied by 10. b_r10: (BP-RP)*10, -128 is no info}
{result: false if the magnitude is not available or if the colour is outside the valid range. No extrapolation}
var
  x,y,bp_g : double;
begin
  result:=false;
  magn:=0;
  b_r10:=-128; {no info}

  if bp_rp_bad then begin magBP:=0; magRP:=0; end;

  x:=magBP-magRP; {only used if both are available}
  y:=magG-magRP;

  if ((magBP<>0) and (magRP<>0) and (abs(x)<=12.7)) then b_r10:=round(x*10);

  case sort_type of
  0,7: begin {Gaia BP}
         if magBP<>0 then
         begin
           magn:=magBP;
           result:=true;
         end
         else
         if magG<>0 then
         begin
           if ((magRP<>0) and (bp_minus_g_from_g_rp(y,bp_g))) then magn:=magG+bp_g {estimate from G-RP}
           else magn:=magG+0.5; {last resort, no colour information}
           result:=true;
         end;
       end;
  1,2: begin {Johnson V}
         if ((magBP<>0) and (magRP<>0) and (x>-0.5) and (x<4.2)) then
         begin
           magn:=magRP-0.00035+x*(0.72659+x*0.06687);
           result:=true;
         end;
       end;
  3:   begin {Johnson-Cousins R. This one uses G-RP, BP is not required}
         if ((magG<>0) and (magRP<>0) and (y>-0.4) and (y<1.5)) then
         begin
           magn:=magRP-0.00026+y*(0.53442+y*(0.02300+y*(-0.16829+y*0.38022)));
           result:=true;
         end;
       end;
  4:   begin {Johnson B, relation for dwarfs. The relation for giants is B-RP=-0.02623+1.15204*x+0.61102*x^2-0.20707*x^3+0.02129*x^4. There is no parallax available to separate them.
               Dwarfs and giants agree up to about BP-RP=1.2 and differ about 0.2 magnitude at BP-RP=2}
         if ((magBP<>0) and (magRP<>0) and (x>-0.5) and (x<4.0)) then
         begin
           magn:=magRP-0.02371+x*(1.27853+x*(0.41407+x*(-0.07369+x*(-0.04321+x*0.00949))));
           result:=true;
         end;
       end;
  5:   begin {Gaia RP}
         if magRP<>0 then
         begin
           magn:=magRP;
           result:=true;
         end
         else
         if magG<>0 then
         begin
           magn:=magG-0.917251070245396; {last resort, constant correction without colour information. Not suited for photometry}
           result:=true;
         end;
       end;
  6:   begin {Cousins Ic}
         if ((magBP<>0) and (magRP<>0)) then
         begin
           if ((x>-0.5) and (x<4.2)) then
           begin
             magn:=magBP-0.02690+x*(-1.06501+x*(-0.00893+x*0.00466));
             result:=true;
           end;
         end
         else
         if magG<>0 then
         begin
           magn:=magG-0.775881459329514; {last resort, constant correction without colour information. Not suited for photometry}
           result:=true;
         end;
       end;
  end;{case}
end;


function transform_gaiaDR4(filter : string; magG,magBP,magRP: double):double;//DR4 transformation 2026-12. Called by transform_gaia. All three magnitudes are available. Result zero is failure or outside the valid range
var
  x,y   : double;
  dummy : integer;
begin
  result:=0;
  x:=magBP-magRP;
  y:=magG-magRP;

  {compute_magnitudeGaiaDR4 returns zero in result if the colour is outside the valid range}
  if filter='V' then compute_magnitudeGaiaDR4(1,magG,magBP,magRP,false,result,dummy)
  else
  if filter='R' then compute_magnitudeGaiaDR4(3,magG,magBP,magRP,false,result,dummy)
  else
  if filter='B' then compute_magnitudeGaiaDR4(4,magG,magBP,magRP,false,result,dummy)
  else
  if filter='I' then compute_magnitudeGaiaDR4(6,magG,magBP,magRP,false,result,dummy)
  else
  if filter='U' then //Johnson-U
  begin
    if ((y>-0.4) and (y<1.5)) then
      result:=magRP-0.21695+y*(3.82313+y*(-7.56314+y*(3.71720+y*(35.21300+y*(-46.07408+y*15.82535)))));
  end
  else
  if filter='SG' then //SDSS-g
  begin
    if ((x>-0.2) and (x<4.0)) then
      result:=magRP-0.14931+x*(0.99655+x*(0.51472+x*(-0.20780+x*0.02287)));
  end
  else
  if filter='SR' then //SDSS-r
  begin
    if ((x>-1.0) and (x<4.0)) then
      result:=magRP+0.12578+x*(0.50155+x*(-0.20705+x*(0.14343-x*0.01927)));
  end
  else
  if filter='SI' then //SDSS-i
  begin
    if ((x>-0.5) and (x<4.0)) then
      result:=magRP+0.33416+x*(-0.03555+x*0.03424);
  end;
end;


function transform_gaia(filter : string; magG,magBP,magRP: double; gaia_release: integer):double;//transformation of Gaia magnitudes. DR4 transformation 2026-12, gaia_release is 3 or 4
var
  Gflux,BPflux,RPflux,c,BminR,Bt,Vt,V : double;
begin
  if filter='BP' then result:=magBP
  else
  if filter='G' then result:=magG {DR4 transformation 2026-12. Is offered in the chart menu but gave no stars}
  else
  begin
    result:=0;//assume failure

    if ((magG<>0) and
        (magBP<>0) and
        (magRP<>0))then
    begin
      {quality check by flux ratio}

      //C:=(BPflux +RPflux)/Gflux  is normally a little above 1 so about 1.15.. So chapter 6 "Gaia Early Data Release 3 Photometric content and validation"
      //if flux is calculated from the magnitudes it is a little above 2}

      //De flux kan ik ook terugrekenen van de magnitude. Dat is gemakkelijker want de flux heb ik nog niet in de database.
      //Het blijkt als je de flux uitrekend dan is de ratio (BPflux+RPflux)/Gflux meestal iets boven circa 2. Maar loopt voor de
      //slechte waarden op tot wel 27. Het idee is nu wanneer deze ratio groter dan 4 en G>BP de G magnitude te gebruiken, anders BP.
      //De conditie G>BP is nodig voor hele rode sterren om te voorkomen dat je een infrarood magnitude neemt.
      Gflux:=power(10,(22-magG)/2.5);
      BPflux:=power(10,(22-magBP)/2.5);
      RPflux:=power(10,(22-magRP)/2.5);
      c:=(BPflux+RPflux)/Gflux;
      if ((c>4) and (magG>magBP))=false then {no straylight do not rely on BP and RP. C is normally a little above 2}
      begin
        if gaia_release=4 then {DR4 transformation 2026-12}
        begin
          result:=transform_gaiaDR4(filter,magG,magBP,magRP);
          exit;
        end;

        {Gaia DR3}
        BminR:=magBP-magRP;
        if filter='V' then //Johnson-Cousins-V. See https://gea.esac.esa.int/archive/documentation/GDR3/Data_processing/chap_cu5pho/cu5pho_sec_photSystem/cu5pho_ssec_photRelations.html
        begin
          if ((BminR>=-0.5) and (BminR<=5.0)) then {formula valid edr3, about 99% of stars}
            result:=magG + 0.02704 - 0.01424*(BminR) + 0.2156*sqr(BminR) -0.01426*sqr(BminR)*(BminR) ;  {edr3}
        end
        else
        if filter='R' then //Johnson-Cousins R
        begin
          if ((BminR>0 {remark J, could be 0.2}) and (BminR<4.0)) then
            result:=magG + 0.02275 - 0.3961*(BminR) + 0.1243*sqr(BminR)+ 0.01396*sqr(BminR)*(BminR) - 0.003775*sqr(sqr(BminR)) ;  {dr3}
        end
        else
        if filter='I' then //Johnson-Cousins I
        begin
          if ((BminR>-0.5) and (BminR<4.5)) then
            result:=magG - 0.01753 - 0.76*(BminR) + 0.0991*sqr(BminR);  {dr3, https://gea.esac.esa.int/archive/documentation/GDR3/Data_processing/chap_cu5pho/cu5pho_sec_photSystem/cu5pho_ssec_photRelations.html}
        end
        else
        if filter='B' then //Johnson-B
        begin
          if ((BminR>-0.3) and (BminR<3.0)) then
          begin
            Vt:=magG + 0.01077 + 0.0682*(BminR) + 0.2387*sqr(BminR) -0.02342*sqr(BminR)*(BminR) ;
            Bt:=magG + 0.004288 + 0.8547*(BminR) -0.1244*sqr(BminR)+ 0.9085*sqr(BminR)*(BminR) - 0.4843*sqr(sqr(BminR))+ 0.06814*sqr(sqr(BminR))*BminR ;
            V:=magG + 0.02704 - 0.01424*(BminR) + 0.2156*sqr(BminR) -0.01426*sqr(BminR)*(BminR) ;

            result:=V + 0.850*(Bt-Vt); //from Tycho catalog, B - V = 0.850 * (BT - VT)
          end;
        end
        else
        if filter='U' then //Johnson-U, rough. Fit to Pecaut & Mamajek dwarf colours (B9V..M3V), rms 0.04 vs table, real scatter 0.1..0.3 mag. Developped by Opus 5.5 Claude.ai
        begin
          if ((BminR>-0.12) and (BminR<2.5)) then
            result:=magG + 0.07792 + BminR*(2.2489 + BminR*(-8.6031 + BminR*(15.508 + BminR*(-10.513 + BminR*(3.0761 - 0.32829*BminR)))));
        end
        else
        if filter='SR' then //SDSS-r
        begin
          if ((BminR>0.0) and (BminR<3.0)) then
            result:=magG + 0.09837 - 0.08592*(BminR) - 0.1907*sqr(BminR) + 0.1701*sqr(BminR)*(BminR) - 0.02263*sqr(sqr(BminR)) ;  {dr3}
        end
        else
        if filter='SI' then //SDSS-i
        begin
          if ((BminR>0.5) and (BminR<2.0)) then
            result:=magG + 0.293 - 0.6404*(BminR) + 0.09609*sqr(BminR) + 0.002104*sqr(BminR)*(BminR);  {dr3}
        end
        else
        if filter='SG' then //SDSS-g
        begin
          if ((BminR>0.3) and (BminR<3.0)) then
            result:=magG - 0.2199 + 0.6365*(BminR) + 0.1548*sqr(BminR) - 0.0064*sqr(BminR)*(BminR);  {dr3}
        end;
      end;
    end;
  end;
end;


procedure convert_magnitudes(passband : string); //convert gaia magnitude to a new magnitude
var
  i : integer;
begin
  database_passband_active:=passband;//DR4 transformation 2026-12, moved up. The online database is now the active one
  if passband=online_passband then exit;//no action. Already the correct type. DR4 transformation 2026-12, was compared with database_passband_active. That one could be set by a local database
  for i:=0 to high(online_database[0]) do
    if online_database[7,i]<>0 then {ESA archive 2026-12. Variable or unreliable G, not suited for photometry}
      online_database[5,i]:=0
    else
      online_database[5,i]:=transform_gaia(passband,online_database[2,i]{G},online_database[3,i]{BP},online_database[4,i]{RP},online_gaia_release);
  online_passband:=passband;//remember last transformation
end;


procedure report_one_star_magnitudes(ra,dec : double; out b,v,r,i,sg,sr,si,g,bp,rp :double; out source_id:int64); //report the database magnitudes for a specfic position. Not efficient but simple
var
  j : integer;
  sep : double;
  source_d: Double absolute source_id;// Absolute variable (same memory location. This allows storing values as 1729381947673099648 as double
begin
  b:=0;
  v:=0;
  r:=0;
  i:=0;
  sg:=0;
  sr:=0;
  si:=0;
  g:=0;
  bp:=0;
  rp:=0;
  if online_database=nil then
  begin
    exit;
  end;
  for j:=0 to high(online_database[0]) do
  begin
    ang_sep(ra,dec,online_database[0,j],online_database[1,j],sep);
    if sep<5*pi/(180*60*60) then //within 5 arcsec
    begin
      reported_star_code:=online_database[7,j];{DR4 selection 2026-12-31}
      b:=transform_gaia('B',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);//BVR Johnson-Cousins
      v:=transform_gaia('V',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);
      r:=transform_gaia('R',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);
      i:=transform_gaia('I',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);
      sg:=transform_gaia('SG',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);//sloan mangitudes
      sr:=transform_gaia('SR',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);
      si:=transform_gaia('SI',online_database[2,j]{G},online_database[3,j]{BP},online_database[4,j]{RP},online_gaia_release);
      g:=online_database[2,j]{G};
      bp:=online_database[3,j]{BP};
      rp:=online_database[4,j]{RP};
      {[5,j] is reserved for transformed magnitudes}
      source_d:=online_database[6,j]; //convert to source_id as original integer using absolute source_id;
      break;
    end;
  end;
end;



procedure extract_stars(slist:Tstringlist); //extract stars
var
  regel  : string;
  p1,p2,p3,p4,p5,count,count2, err : integer;
  g,bp,rp,ra,dec   : double;
  datalines : boolean;

  source_id: Int64; // for large nuumbers like 1729381947673099648
  source_d : Double absolute source_id;

  // Absolute variable (same memory location)
//  thestars : array of array of double;
//  magn_histogram : array [0..23*40] of integer;//contains magnitude count from 0.0 to magnitude 23.0 in steps of 0.025 magnitude
begin
  //--------------- --------------- --------- ---------
  //                                  G         BP
  //RA_ICRS (deg)   DE_ICRS (deg)   mag (mag) mag (mag)
  //--------------- --------------- --------- ---------
  //086.58690478866 -10.38175731298 20.486355 20.757553
  //086.57689784801 -10.37081756215 20.496525 21.346535
  //086.57543967588 -10.36071651144 20.726021 21.413324

  datalines:=false;
  count2:=0;
  database_passband_active:=''; //By definition since new stars are loaded. So the procedure convert_magnitudes should convert the magnitudes again.
  online_passband:='';{DR4 transformation 2026-12}
  online_gaia_release:=3;{DR4 transformation 2026-12. Vizier table I/355 is Gaia DR3}

  setlength(online_database,8,slist.count);//ESA archive 2026-12, position 7 added. Zero or a code if the star is not suited for photometry. position 5 will contain later the converted magnitude, position 6 contains the Gaia source indentifier
  count:=35;{skip first part}
  while count<slist.count-2 do
  begin
    regel:=slist[count];
    inc(count);
    if datalines then //Data from Vizier
    begin
      {magnitude}
      p1:=pos(' ',regel);{first column changes in width}
      p2:=posex(' ',regel,p1+3);//there could be two spaces so skip at least 3
      p3:=posex(' ',regel,p2+3);
      p4:=posex(' ',regel,p3+3);
      p5:=posex(' ',regel,p4+3);
      if ((p3>0) and (ord(regel[1])>=48) and (ord(regel[1])<=57)) then //this is a real line of the star list. number lines between  char(48) and char(57)
      begin
        val(copy(regel,1,p1-1),ra,err);//ra
        online_database[0,count2]:=ra*pi/180;
        val(copy(regel,p1+1,p2-p1-1),dec,err);//dec
        online_database[1,count2]:=dec*pi/180;
        val(copy(regel,p2+1,p3-p2-1),g,err);//G
        online_database[2,count2]:=g;

        val(copy(regel,p3+1,p4-p3-1),bp,err);//Bp
        online_database[3,count2]:=bp;

        val(copy(regel,p4+1,p5-p4-1),rp,err);//Rp
        online_database[4,count2]:=rp;

        online_database[5,count2]:=bp;//store default the BP magnitude here. Could be calculated V, B or R later

        val(copy(regel,p5+1,99),source_id,err);//source number
        online_database[6,count2]:=source_d ;//store as double
        online_database[7,count2]:=0;//ESA archive 2026-12. No quality information

        inc(count2);//stars read
      end;
    end {correct line of star list}
    else
    if copy(regel,1,7)='RA_ICRS' then //data begins
    begin
      datalines:=true;
      inc(count);//skip one more line containing --------------- --------------- --------- ---------
    end;
  end;

  SetLength(online_database,8,count2);{set array length. ESA archive 2026-12, was 7}
 // memo2_message(inttostr(count2)+' Gaia stars available');
end;


{################# ESA Gaia archive, ESA archive 2026-12 #########################}

function online_source: integer;//The source selected in tab settings. 0 is Vizier (Gaia DR3), 3 is ESA archive Gaia DR3, 4 is ESA archive Gaia DR4
var
  s : string;
begin
  s:=uppercase(stackmenu1.vizier_server1.text);
  if pos('ESA ',s)=0 then result:=0
  else
  if pos('DR3',s)>0 then result:=3
  else
    result:=4;
end;


function online_database_outdated: boolean;//True if the stars in memory are from an other source than the one selected now
begin
  result:=((online_database<>nil) and (loaded_source<>online_source));
end;


function esa_error_message(s: string): string;//Extract the message from the HTML or VOTable error page of the ESA archive
var
  i     : integer;
  intag : boolean;
begin
  result:='';
  intag:=false;
  for i:=1 to min(length(s),20000) do
  begin
    if s[i]='<' then begin intag:=true; result:=result+' '; end
    else
    if s[i]='>' then intag:=false
    else
    if intag=false then
    begin
      if s[i]<' ' then result:=result+' ' {line feed}
      else
      result:=result+s[i];
    end;
  end;
  while pos('  ',result)>0 do result:=stringreplace(result,'  ',' ',[rfReplaceAll]);
  i:=pos('Message:',result);
  if i>0 then delete(result,1,i+length('Message:')-1);
  result:=copy(trim(result),1,400);
end;


function esa_query(query: string; out csv: string): boolean;//Execute an ADQL query at the ESA Gaia archive. The result is in csv format
const
  esa_url='https://gea.esac.esa.int/tap-server/tap/sync';
  max_attempts=10;
var
  status,attempt,i : integer;
begin
  result:=false;
  attempt:=0;
  repeat
    inc(attempt);
    csv:=post_http(esa_url,'REQUEST=doQuery&LANG=ADQL&FORMAT=csv&QUERY='+EncodeURLElement(query),status);
    application.processmessages;
    if esc_pressed then exit;

    if ((status=200) and (pos('source_id',lowercase(copy(csv,1,200)))>0)) then {The first line contains the column names}
    begin
      result:=true;
      exit;
    end;

    if ((status=503) and (attempt<max_attempts)) then {server is overloaded, happens regularly. Try again}
    begin
      memo2_message('ESA Gaia archive is busy. Attempt '+inttostr(attempt)+' of '+inttostr(max_attempts)+'. Will try again in 10 seconds. Press Esc to stop.');
      for i:=1 to 100 do
      begin
        sleep(100);
        application.processmessages;
        if esc_pressed then exit;
      end;
    end
    else
    attempt:=max_attempts;{stop}
  until attempt>=max_attempts;

  if status=0 then
    memo2_message('No response from the ESA Gaia archive. Check the internet connection.')
  else
    memo2_message('ESA Gaia archive error, status '+inttostr(status)+': '+esa_error_message(csv));
  memo2_message('█ █ █ █ █ █ Could not retrieve stars from the ESA Gaia archive. Try again later or select an other server in tab settings █ █ █ █ █ █');
end;


type
  Tcsv_fields = array of string;

procedure split_csv(const regel: string; var fields: Tcsv_fields; out nr: integer);//Split a line of a csv file. Quotes are removed
var
  i      : integer;
  quoted : boolean;
  s      : string;
begin
  nr:=0;
  quoted:=false;
  s:='';
  for i:=1 to length(regel)+1 do
  begin
    if ((i>length(regel)) or ((regel[i]=',') and (quoted=false))) then
    begin
      if nr>=length(fields) then setlength(fields,nr+20);
      fields[nr]:=trim(s);
      inc(nr);
      s:='';
    end
    else
    if regel[i]='"' then quoted:=not quoted
    else
    s:=s+regel[i];
  end;
end;


function esa_circle(ra,dec,radius: double): string;//The position part of the query. Input in radians
var
  ra8,dec8,radius8 : string;
begin
  str(ra*180/pi:0:8,ra8);
  str(dec*180/pi:0:8,dec8);
  str(radius*180/pi:0:8,radius8);
  result:='1=CONTAINS(POINT(''ICRS'',ra,dec),CIRCLE(''ICRS'','+ra8+','+dec8+','+radius8+'))';
end;


function image_epoch: double;//Epoch of the image in years. Zero if unknown
var
  store_start,store_mid,store_end : double;
begin
  result:=0;
  store_start:=jd_start;{date_to_jd changes these global variables}
  store_mid:=jd_mid;
  store_end:=jd_end;
  date_to_jd(head.date_obs,head.date_avg,head.exposure);{convert date-obs to jd_start, jd_mid}
  if jd_mid>2400000 then result:=2000+(jd_mid-2451545)/365.25;
  jd_start:=store_start;
  jd_mid:=store_mid;
  jd_end:=store_end;
end;


function flux_excess_corrected(excess,bp_rp: double): double;{DR4 selection 2026-12-31. The corrected flux excess C* for Gaia DR4. Input is (BP flux + RP flux)/G flux and BP-RP}
{The same as in the program Gaia_DR4_to_1476. The DR3 polynomial of Riello et al. 2021 with the measured offset for DR4. So for DR4 only}
const
  OFFSET_X : array[0..8] of double = (-0.25,0.25,0.75,1.25,1.75,2.25,2.75,3.5,4.5);{BP-RP}
  OFFSET_Y : array[0..8] of double = (0.081,0.079,0.093,0.107,0.131,0.153,0.171,0.192,0.212);{median C* of DR4 with the DR3 polynomial}
var
  f,offset : double;
  i        : integer;
begin
  if bp_rp<0.5 then f:=1.154360+bp_rp*(0.033772+bp_rp*0.032277)
  else
  if bp_rp<4.0 then f:=1.162004+bp_rp*(0.011464+bp_rp*(0.049255-bp_rp*0.005879))
  else
  f:=1.057572+0.140537*bp_rp;

  if bp_rp<=OFFSET_X[0] then offset:=OFFSET_Y[0]
  else
  if bp_rp>=OFFSET_X[high(OFFSET_X)] then offset:=OFFSET_Y[high(OFFSET_Y)]
  else
  begin
    i:=0;
    while bp_rp>OFFSET_X[i+1] do inc(i);{find the interval. Stops always since bp_rp is smaller than the last value}
    offset:=OFFSET_Y[i]+(OFFSET_Y[i+1]-OFFSET_Y[i])*(bp_rp-OFFSET_X[i])/(OFFSET_X[i+1]-OFFSET_X[i]);
  end;
  result:=excess-f-offset;
end;


function photometry_code_DR4(magG : double; var magBP,magRP: double; excess: double; bp_flagged,rp_flagged,variable_star,unreliable_g: boolean): integer;{DR4 selection 2026-12-31. Zero if the star is suited for photometry, else a PHOT_ code}
{The same rules and the same order as in the program Gaia_DR4_to_1476 for the P databases. Not included are the rules for close pairs and hidden stars, so no code PHOT_MERGED}
{magBP and magRP are set at zero if they should not be used. excess is (BP flux + RP flux)/G flux, zero if not available}
const
  BP_MAX_BRIGHTER = 1.0; {BP more than this brighter than G is impossible}
  RP_MAX_BRIGHTER = 2.5; {RP more than this brighter than G is impossible}
var
  flagged,blend : boolean;
begin
  if magG=0 then begin result:=PHOT_UNRELIABLE_G; exit; end;{no G}

  if ((magBP<>0) and (magBP<magG-BP_MAX_BRIGHTER)) then magBP:=0;{ignore impossible values}
  if ((magRP<>0) and (magRP<magG-RP_MAX_BRIGHTER)) then magRP:=0;

  flagged:=((bp_flagged) or (rp_flagged));{flagged by DPAC}

  blend:=false;
  if ((flagged=false) and (magBP<>0) and (magRP<>0) and (excess>0)) then
    blend:=abs(flux_excess_corrected(excess,magBP-magRP))>max(0.05,3*(0.0059898+8.817481E-12*power(max(0.0,magG),7.618399)));{3 sigma, Riello et al. 2021, equation 18}

  if unreliable_g then result:=PHOT_UNRELIABLE_G
  else
  if magBP=0 then result:=PHOT_NO_BP
  else
  if ((flagged) or (blend)) then result:=PHOT_BP_REJECTED
  else
  if variable_star then result:=PHOT_VARIABLE
  else
  result:=0;

  if ((flagged) and (magBP<>0) and (magRP<>0)) then {do not use the flagged values. The annotation will use G+0.5}
  begin
    magBP:=0;
    magRP:=0;
  end;
end;


function read_stars_esa(ra,dec,radius,box_width,box_height,magli: double; magn_column: string; max_rows,release: integer; out stars: Tstar_list; out nr_unsuited: integer): boolean;//Read stars from the ESA Gaia archive
{ra,dec,radius,box_width,box_height in radians. If box_width is not zero then stars outside the box are ignored}
{magn_column: the column for the magnitude limit and for the sorting, phot_bp_mean_mag or phot_g_mean_mag}
{release: 3 or 4 for Gaia DR3 or DR4}
{stars[0..7,..]: ra, dec [radians] at the date of the image, G, BP, RP, BP, source identifier, code. The magnitudes are zero if not available. Code is zero if the star is suited for photometry, else a PHOT_ code. Stars with a code are kept for the annotation}
var
  csv,query,mag_lim,flag  : string;
  slist  : TStringList;
  fields : Tcsv_fields;
  i,j,nr,count,err,c_id,c_ra,c_dec,c_pmra,c_pmdec,c_epoch,c_g,c_bp,c_rp,c_var,c_unreliable,
  c_g_flux,c_bp_flux,c_rp_flux,c_bp_n,c_rp_n : integer; {DR4 selection 2026-12-31}
  excess : double;
  variable_star,unreliable_g : boolean;
  ra2,dec2,epoch,dt,delta_ra : double;
  source_id: Int64; // for large numbers like 1729381947673099648
  source_d : Double absolute source_id;

    function field_value(column: integer): double;{zero if the field is empty}
    var
      err2 : integer;
    begin
      result:=0;
      if ((column<0) or (column>=nr)) then exit;
      val(fields[column],result,err2);
      if err2<>0 then result:=0;
    end;

    function field_is_null(column: integer): boolean;{DR4 selection 2026-12-31. True if the column is there but without a number}
    var
      err2  : integer;
      dummy : double;
    begin
      result:=false;
      if ((column<0) or (column>=nr)) then exit;
      val(fields[column],dummy,err2);
      result:=err2<>0;
    end;
begin
  result:=false;
  stars:=nil;
  nr_unsuited:=0;
  fields:=nil;

  str(magli:0:2,mag_lim);
  query:='SELECT TOP '+inttostr(max_rows)+' source_id,ra,dec,pmra,pmdec,ref_epoch,phot_g_mean_mag,phot_bp_mean_mag,phot_rp_mean_mag,phot_variable_flag';
  if release=4 then query:=query+',unreliable_g_photometry,phot_g_mean_flux,phot_bp_mean_flux,phot_rp_mean_flux,phot_bp_n_obs,phot_rp_n_obs';{unreliable_g_photometry is not in DR3. DR4 selection 2026-12-31, flux and n_obs added}
  query:=query+' FROM gaiadr'+inttostr(release)+'.gaia_source WHERE '+esa_circle(ra,dec,radius)+' AND '+magn_column+'<'+mag_lim+' ORDER BY '+magn_column;

  if esa_query(query,csv)=false then exit;

  slist:=TStringList.Create;
  try
    slist.text:=csv;
    csv:='';{free memory}

    {find the columns by name}
    c_id:=-1; c_ra:=-1; c_dec:=-1; c_pmra:=-1; c_pmdec:=-1; c_epoch:=-1; c_g:=-1; c_bp:=-1; c_rp:=-1; c_var:=-1; c_unreliable:=-1;
    c_g_flux:=-1; c_bp_flux:=-1; c_rp_flux:=-1; c_bp_n:=-1; c_rp_n:=-1;{DR4 selection 2026-12-31}
    split_csv(lowercase(slist[0]),fields,nr);
    for j:=0 to nr-1 do
    begin
      if fields[j]='source_id' then c_id:=j
      else
      if fields[j]='ra' then c_ra:=j
      else
      if fields[j]='dec' then c_dec:=j
      else
      if fields[j]='pmra' then c_pmra:=j
      else
      if fields[j]='pmdec' then c_pmdec:=j
      else
      if fields[j]='ref_epoch' then c_epoch:=j
      else
      if fields[j]='phot_g_mean_mag' then c_g:=j
      else
      if fields[j]='phot_bp_mean_mag' then c_bp:=j
      else
      if fields[j]='phot_rp_mean_mag' then c_rp:=j
      else
      if fields[j]='phot_variable_flag' then c_var:=j
      else
      if fields[j]='unreliable_g_photometry' then c_unreliable:=j
      else {DR4 selection 2026-12-31}
      if fields[j]='phot_g_mean_flux' then c_g_flux:=j
      else
      if fields[j]='phot_bp_mean_flux' then c_bp_flux:=j
      else
      if fields[j]='phot_rp_mean_flux' then c_rp_flux:=j
      else
      if fields[j]='phot_bp_n_obs' then c_bp_n:=j
      else
      if fields[j]='phot_rp_n_obs' then c_rp_n:=j;
    end;
    if ((c_id<0) or (c_ra<0) or (c_dec<0) or (c_g<0) or (c_bp<0) or (c_rp<0)) then
    begin
      memo2_message('Error, unexpected response of the ESA Gaia archive: '+copy(slist[0],1,300));
      exit;{jump to finally}
    end;

    epoch:=image_epoch;
    if epoch=0 then memo2_message('Warning, the date of the image is unknown. No correction for proper motion.');

    setlength(stars,8,slist.count);
    count:=0;
    for i:=1 to slist.count-1 do
    begin
      split_csv(slist[i],fields,nr);
      if nr>max(c_ra,c_dec) then {not an empty line}
      begin
        ra2:=field_value(c_ra)*pi/180;
        dec2:=field_value(c_dec)*pi/180;

        {proper motion from the reference epoch, J2017.5 for DR4 and J2016.0 for DR3, to the date of the image. pmra is in mas/year and contains already the factor cos(dec)}
        dt:=field_value(c_epoch);
        if ((epoch<>0) and (dt<>0)) then
        begin
          dt:=epoch-dt;{years}
          ra2:=ra2+field_value(c_pmra)*dt*pi/(180*3600*1000*max(0.00001,cos(dec2)));
          dec2:=dec2+field_value(c_pmdec)*dt*pi/(180*3600*1000);
          if ra2<0 then ra2:=ra2+2*pi;
          if ra2>=2*pi then ra2:=ra2-2*pi;
        end;

        delta_ra:=abs(ra2-ra);
        if delta_ra>pi then delta_ra:=2*pi-delta_ra;
        if ((box_width=0) or ((abs(dec2-dec)<=box_height/2) and (delta_ra*cos(dec2)<=box_width/2))) then
        begin
          stars[0,count]:=ra2;
          stars[1,count]:=dec2;
          stars[2,count]:=field_value(c_g);
          stars[3,count]:=field_value(c_bp);
          stars[4,count]:=field_value(c_rp);
          val(fields[c_id],source_id,err);
          stars[6,count]:=source_d;{integer stored as double}

          {DR4 selection 2026-12-31. A star with a code is not used for photometry}
          variable_star:=((c_var>=0) and (c_var<nr) and (uppercase(fields[c_var])='VARIABLE'));
          if release=4 then
          begin
            unreliable_g:=false;
            if ((c_unreliable>=0) and (c_unreliable<nr)) then
            begin
              flag:=lowercase(fields[c_unreliable]);
              unreliable_g:=((flag='true') or (flag='t') or (flag='1'));
            end;
            excess:=0;{not available. DR4 does not contain phot_bp_rp_excess_factor, so calculate it}
            if ((field_value(c_g_flux)>0) and (field_value(c_bp_flux)>0) and (field_value(c_rp_flux)>0)) then
              excess:=(field_value(c_bp_flux)+field_value(c_rp_flux))/field_value(c_g_flux);
            {phot_bp_n_obs and phot_rp_n_obs are null if the photometry is flagged by DPAC as unreliable. Zero is no photometry}
            stars[7,count]:=photometry_code_DR4(stars[2,count],{var} stars[3,count],stars[4,count],excess,field_is_null(c_bp_n),field_is_null(c_rp_n),variable_star,unreliable_g);
          end
          else
          begin {Gaia DR3}
            stars[7,count]:=0;
            if variable_star then stars[7,count]:=PHOT_VARIABLE;
          end;
          stars[5,count]:=stars[3,count];{default the BP magnitude}

          if stars[7,count]<>0 then inc(nr_unsuited);
          inc(count);
        end;
      end;
    end;
    setlength(stars,8,count);

    if ((slist.count-1>=max_rows) or (slist.count-1=50000)) then {50000 could be the limit of the archive for anonymous users}
      memo2_message('Warning, the number of stars is limited by the ESA Gaia archive to '+inttostr(slist.count-1)+'. The faintest stars are missing!');
    if count=0 then
      memo2_message('No stars found in the ESA Gaia archive for this position and magnitude limit.')
    else
      result:=true;
  finally
    slist.free;
  end;
end;


function read_stars_online_esa(telescope_ra,telescope_dec,search_field, magli : double; release: integer): boolean;//Fill online_database with stars from the ESA Gaia archive
var
  stars  : Tstar_list;
  radius,half_diagonal,epoch : double;
  nr_unsuited : integer;
  magn_column : string; {DR4 selection 2026-12-31}
begin
  result:=false;
  esc_pressed:=false;

  radius:=search_field/sqrt(2);{circle around the square search field}
  half_diagonal:=0.5*sqrt(sqr(head.width*head.cdelt1)+sqr(head.height*head.cdelt2))*pi/180;{radius of the circle around the image}
  if half_diagonal>0 then radius:=min(radius,half_diagonal*1.05);{do not request more stars then required. For most calls search_field is already the image diagonal}

  memo2_message('Downloading Gaia DR'+inttostr(release)+' stars from the ESA archive down to magnitude '+floattostrF(magli,ffFixed,0,2)+'. This can take 60 seconds or more ......');
  if search_field*180/pi>=3.5 then
    memo2_message('Warning, for this large FOV the star retrieval from the ESA archive will likely fail or be incomplete!!!');

  if release=4 then magn_column:='phot_g_mean_mag' {DR4 selection 2026-12-31. Limit on G, so also the stars without BP are received. They are required for the annotation of unknown stars}
  else magn_column:='phot_bp_mean_mag';
  if read_stars_esa(telescope_ra,telescope_dec,radius,0,0 {no box},magli,magn_column,200000,release,{out} stars,nr_unsuited)=false then exit; {keep the old stars. The error is already reported}

  online_database:=stars;
  online_gaia_release:=release;
  loaded_source:=release;
  gaia_ra:=telescope_ra; //store to test if data is still valid
  gaia_dec:=telescope_dec;//store to test if data is still valid
  gaia_magn_limit:=magli;//store limiting magnitude
  database_passband_active:=''; //new stars, so the procedure convert_magnitudes should convert the magnitudes again.
  online_passband:='';

  memo2_message(inttostr(length(stars[0]))+' stars downloaded. '+inttostr(nr_unsuited)+' of these are variable, a blend or have unreliable photometry and will not be used for photometric calibration.');
  epoch:=image_epoch;
  if epoch<>0 then memo2_message('Star positions corrected for proper motion to the image epoch '+floattostrF(epoch,ffFixed,0,2));
  result:=true;
end;


function esa_table_to_html(ra,dec,radius: double; release: integer; filename: string): boolean;//Write a table of the Gaia stars around a position to a HTML file
var
  csv,query : string;
  slist,html : TStringList;
  fields : Tcsv_fields;
  i,j,nr : integer;
  regel,cell : string;
begin
  result:=false;
  esc_pressed:=false;
  fields:=nil;
  query:='SELECT TOP 300 source_id,ra,dec,ref_epoch,parallax,pmra,pmdec,phot_g_mean_mag,phot_bp_mean_mag,phot_rp_mean_mag,phot_variable_flag';
  if release=4 then query:=query+',unreliable_g_photometry';
  if esa_query(query+' FROM gaiadr'+inttostr(release)+'.gaia_source WHERE '+esa_circle(ra,dec,radius)+' ORDER BY phot_g_mean_mag',csv)=false then exit;

  slist:=TStringList.Create;
  html:=TStringList.Create;
  try
    slist.text:=csv;
    html.add('<!DOCTYPE html><html><head><meta charset="utf-8"><title>Gaia DR'+inttostr(release)+'</title>');
    html.add('<style>body{font-family:sans-serif} table{border-collapse:collapse} td,th{border:1px solid #aaa;padding:3px 8px;text-align:right}</style></head><body>');
    html.add('<h3>Gaia DR'+inttostr(release)+', ESA Gaia archive. '+inttostr(slist.count-1)+' stars, sorted on G magnitude</h3><table>');
    for i:=0 to slist.count-1 do
    begin
      split_csv(slist[i],fields,nr);
      if i=0 then cell:='th' else cell:='td';
      regel:='<tr>';
      for j:=0 to nr-1 do
        regel:=regel+'<'+cell+'>'+fields[j]+'</'+cell+'>';
      html.add(regel+'</tr>');
    end;
    html.add('</table><p>Positions are for the reference epoch ref_epoch. Units: ra, dec in degrees, parallax in mas, pmra and pmdec in mas/year.</p></body></html>');
    try
      html.savetofile(filename);
      result:=true;
    except
      memo2_message('Error, could not write file '+filename);
    end;
  finally
    slist.free;
    html.free;
  end;
end;


function read_stars_online(telescope_ra,telescope_dec,search_field, magli : double): boolean;{read star from star database}
var
  ra8,dec8,sgn,window_size,field,url,mag_lim : string;
  slist: TStringList;
begin
  result:=false;
  if online_source<>0 then {ESA archive 2026-12}
  begin
    result:=read_stars_online_esa(telescope_ra,telescope_dec,search_field,magli,online_source);
    exit;
  end;

  str(abs(telescope_dec*180/pi) :3:10,dec8);
  if telescope_dec>=0 then sgn:='%2B'{+}  else sgn:='%2D'{-} ;
  str(abs(telescope_ra*180/pi) :3:10,ra8);
  esc_pressed:=false;

  field:=floattostr6(search_field*3600*180/pi);

  window_size:='&-c.bs='+ field+'/'+field;{square box}
  {-c.geom=b  square box, -c.bs=10 box size 10arc
  else radius}

  try
    slist := TStringList.Create;

    mag_lim:=floattostrF(magli,ffFixed,0,2); {BP~GP+0.5}
    memo2_message('Downloading Gaia stars from Vizier down to magnitude '+mag_lim+'. This can take 60 seconds or more ......');

    if search_field*180/pi>=3.5 then
      memo2_message('Warning, for this large FOV the star retrieval from Vizier will likely take minutes or fail!!!');

    url:=stackmenu1.vizier_server1.text+'/viz-bin/asu-txt?-source=I/355/Gaiadr3&-out=RA_ICRS,DE_ICRS,Gmag,BPmag,RPmag,Source&-c='+ra8+sgn+dec8+window_size+'&-out.max=200000&BPmag=%3C'+mag_lim;  //send < as %3C
    //url:='http://vizier.u-strasbg.fr/viz-bin/asu-txt?-source=I/355/Gaiadr3&-out=RA_ICRS,DE_ICRS,Gmag,BPmag,RPmag&-c='+ra8+sgn+dec8+window_size+'&-out.max=200000&BPmag=%3C'+mag_lim; //send < as %3C
       // http://vizier.u-strasbg.fr/viz-bin/asu-txt?-source=I/355/Gaiadr3&-out=RA_ICRS,DE_ICRS,Gmag,BPmag,RPmag&-c=41.9723905228%2B15.5128350596&-c.bs=9968.171892/9968.171892&-out.max=200000&BPmag=<16.90

    // see also https://vizier.cds.unistra.fr/doc/asu-summary.htx

{    url := 'http://vizier.cfa.harvard.edu/viz-bin/asu-txt?-source=I/355/Gaiadr3'
         + '&-out=RA_ICRS,DE_ICRS,Gmag,BPmag,RPmag'
         + '&-c=28.1799982178%2B36.1424597760'
         + '&-c.bs=9968.773643/9968.773643'
         + '&-out.max=200000'
         + '&BPmag=%3C15.70';
 }

    slist.Text := get_http(url);//move info to Tstringlist
    application.processmessages;
    if esc_pressed then
    begin
      exit;//jump to finally and slist.free there
    end;
    if slist.count<=31 then
    begin
      memo2_message('List received is empthy! url: '+url);
      memo2_message('█ █ █ █ █ █ Check internet connection or select an other Vizier server in tab settings █ █ █ █ █ █');
    end
    else
    begin
      memo2_message('About '+inttostr(slist.count-31)+' stars downloaded.');
      gaia_ra:=telescope_ra; //store to test if data is still valid
      gaia_dec:=telescope_dec;//store to test if data is still valid
      gaia_magn_limit:=magli;//store limiting magnitude
      extract_stars(slist );
      loaded_source:=0;{ESA archive 2026-12}
      result:=true;{no errors}
    end;
  finally
    slist.Free;
  end;
end;

end.


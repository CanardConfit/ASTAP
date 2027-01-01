unit unit_aavso; //aavso report unit
{Copyright (C) 2021, 2026 by Han Kleijn, www.hnsky.org
 email: han.k.. at...hnsky.org

 This Source Code Form is subject to the terms of the Mozilla Public
 License, v. 2.0. If a copy of the MPL was not distributed with this
 file, You can obtain one at https://mozilla.org/MPL/2.0/.   }

//  This source code is available at:
// Master:
//   https://sourceforge.net/p/astap-program/
// Irregularly updated:
//   https://github.com/han-k59/astap


{Following the older CCDPhotometryGuide v1.1 2015, the transformation for an two color image series is as follows:

Without transformation
Vvar=Δv+Vcomp 1)

 Δv is the instrumental magnitude of the variable minus the instrumental magnitude of the comparison star or vvar- vcomp
 Vcomp is the published V–magnitude of the comparison star

With transformation
Vvar=Δv + Tv_bv * Δ(B-V) + Vcomp 2)

Δ(B-V) is the difference in the standard color of the variable versus the standard color of the comparison star and is equal to Tbv * Δ(b-v). In other words, you can derive Δ(B-V) by multiplying your color transform by the measured color difference between the variable and comparison star, Δ(b-v). Then formula 2) can be written as:

Vvar=Δv + Tv_bv * Tbv * Δ(b-v) + Vcomp 3)

Vvar=Δv + Tv_bv * Tbv *((b-v)var - (b-v)comp) +Vcomp 4)

• (b−v)var−(b−v)comp: how different the instrumental colors of the variable and comparison star are.
• Tbv: converts instrumental color difference → standard color difference.
• Tv_bv: tells how much a difference in B ⁣− ⁣V shifts the V magnitude in the system.


For an ensemble of comparison stars I want to apply the following:

    Pairing: For a V image, find a B image with the nearest time stamp.
    Instrumental Δv := -2.5 * log10(Flux_v_var/∑Flux_v_comp)
    Instrumental (b−v)var​ := -2.5 * log10(Flux_b_var / Flux_v_var)
    Instrumental (b-v)comp := -2.5 * log10(∑Flux_b_comp / ∑Flux_v_comp)
    Catalog Vcomp:= -2.5 * log10(∑(10^-0.4Vcatalog_comp))


You can combine Δv+ Vcomp and write it as:
  Vvar​=Δv+(Tv_bv​⋅Tbv​⋅[(b−v)var​−(b−v)comp​])+Vcomp​     4)

  equals

  Vvar​= -2.5 * log10( Flux_v_var*∑(10^-0.4Vcatalog_comp)/∑Flux_v_comp)  +(Tv_bv​⋅Tbv​⋅[(b−v)var​−(b−v)comp​])     5)

Where
  Flux_v_var is the measured flux of the variable star.
  Flux_v_comp are the measured flux values of the comparison stars.
  Vcatalog_comp are the catalog magnitudes of the comparison stars.}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, math,
  clipbrd, ExtCtrls, Menus, Buttons, CheckLst, strutils,comctrls, PairSplitter,
  inifiles,
  astap_main;

type

  { Tform_aavso1 }

  Tform_aavso1 = class(TForm)
    abbrv_variable1: TCheckListBox;
    abrv_check1: TComboBox;
    abrv_check2: TComboBox;
    abrv_comp1: TCheckListBox;
    apply_transformation1: TCheckBox;
    baa_style1: TCheckBox;
    delimiter1: TComboBox;
    gaia_ensemble1: TCheckBox;
    GroupBox_variables1: TGroupBox;
    GroupBox_check1: TGroupBox;
    GroupBox_comp_stars1: TGroupBox;
    GroupBox_checkstar1: TGroupBox;
    hjd1: TCheckBox;
    Image_photometry1: TImage;
    colour_var1: TLabel;
    Label1: TLabel;
    Label4: TLabel;
    Memo1: TMemo;
    deselectcomp1: TMenuItem;
    select_in_listview7: TMenuItem;
    obscode1: TEdit;
    obstype1: TComboBox;
    PairSplitter1: TPairSplitter;
    PairSplitterSide1: TPairSplitterSide;
    PairSplitterSide2: TPairSplitterSide;
    Panel_top_menu1: TPanel;
    PopupMenu_comp1: TPopupMenu;
    report_error1: TLabel;
    report_to_clipboard1: TButton;
    report_to_file1: TButton;
    selectall1: TMenuItem;
    deselectall1: TMenuItem;
    PopupMenu_variables1: TPopupMenu;
    Separator1: TMenuItem;
    name_variable2: TEdit;
    MenuItem1: TMenuItem;
    PopupMenu1: TPopupMenu;
    SaveDialog1: TSaveDialog;
    sigma_check1: TLabel;
    sigma_mzero1: TLabel;
    sort_alphabetically1: TCheckBox;
    test_button1: TButton;
    procedure abbrv_variable1Click(Sender: TObject);
    procedure abbrv_variable1ClickCheck(Sender: TObject);
    procedure abrv_comp1Change(Sender: TObject);
    procedure abbrv_comp1ItemClick(Sender: TObject; Index: integer);
    procedure abrv_comp1Click(Sender: TObject);
    procedure abrv_comp1ClickCheck(Sender: TObject);
    procedure deselectall1Click(Sender: TObject);
    procedure deselectcomp1Click(Sender: TObject);
    procedure select_in_listview7Click(Sender: TObject);
    procedure selectall1Click(Sender: TObject);
    procedure test_button1Click(Sender: TObject);
    procedure delta_bv2Change(Sender: TObject);
    procedure gaia_ensemble1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure hjd1Change(Sender: TObject);
    procedure Image_photometry1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure MenuItem1Click(Sender: TObject);
    procedure abrv_check1Change(Sender: TObject);
    procedure abbrv_variable1Change(Sender: TObject);
    procedure report_to_clipboard1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure sort_alphabetically1Change(Sender: TObject);
    procedure suggest_check1Change(Sender: TObject);
  private

  public

  end;

var
  form_aavso1: Tform_aavso1;

var
  obscode       : string='';
  abbrev_check  : string='';
  abbrev_comp   : Tstring_array;
  abbrev_var    : Tstring_array;
  delim_pos  : integer=0;
  to_clipboard  : boolean=true;
  baa_style  : boolean=false;
  sort_alphabetically: boolean=false;
  apply_transformation: boolean=false;
  hjd_date   : boolean=false;
  aavso_filter_index: integer=0;
  ensemble_database : boolean=true;
  obstype : integer=0;
  variable_clean: string='';
  report_stars: string='';
  report_stars_short: string='';//used for the local .ini file

var
  aavso_report : string;

// for storing listview data
var
  // Column information
  ColumnTitles: array of string;
  ColumnTags: array of Integer;

  // Row information
  RowChecked: array of Boolean;

  // Subitem information (2D arrays: [row][column])
  SubItemDouble: array of array of Double;  // Converted double values
  SubItemImages: array of Integer;         // Only for the filtered column (1D array per row)


procedure plot_graph; {plot curve}
function retrieve_documented_magnitude(use_array:boolean; filter,columnr: integer; s: string): double;//retrieve comp magnitude from the abbrv string or online VSP
procedure calc_sd_and_mean(list: array of double; leng : integer; out sd,mean: double);// calculate sd and mean of an array of doubles}
procedure ExtractListViewDataToArrays(ListView: TListView; P_filter: Integer);
procedure load_photometry_settings(lpath: string);
procedure save_photometry_settings(lpath:string); //save photometry settings for this report

implementation


{$R *.lfm}
uses //astap_main,
     unit_online_gaia, {ESA archive 2026-12, for online_gaia_release}
     unit_stack,
     unit_star_database,{for name_database only}
     unit_annotation,
     unit_transformation;//for variable_list


type
    Tstarinfo = record
                   x   : double;
                   str : string;
                 end;

    Tcomps_info = record
           valid : boolean;
           ratio,  //average ratio
           sd_comp, //ensemble
           documented_comp_magn,   //single or ensemble
           sum_flux_documented,
           sum_flux_measured  : double;
           icon    : integer; //just extra
           warning : string;
         end;

    Tcolor_info = record
           b_v_var,  //b-v colour_var1 of the var
           v_r_var,
           r_i_var,
           sg_sr_var,
           sr_si_var,

           b_v_comp, //b-v colour_var1 of the comparison star
           v_r_comp,
           r_i_comp,
           sg_sr_comp,//Sloan  g'-r'
           sr_si_comp //Sloan  r'-i'
           : double;
    end;


var
  jd_min,jd_max,magn_min,magn_max : double;
  w,h,bspace,column_check,wtext  :integer;
  column_comps,column_vars : Tinteger_array;
  test_mode : boolean;
  jd_mouse  : double;//jd_mid of mouse position
  photometry_stdev : array[0..29] of double;//stdev for each filter
  comps_info : array of Tcomps_info;
  color_info : array of Tcolor_info;

function floattostr3(x:double):string;
begin
  str(x:0:3,result);
end;


procedure calc_sd_and_mean(list: array of double; leng : integer; out sd,mean: double);// calculate sd and mean of an array of doubles}
var
  i : integer;
begin
  mean:=0;
  sd:=0;
  if leng=0 then exit;

  for i:=0 to leng-1 do
    mean:=mean+list[i];
  mean:=mean/leng;

  for i:=0 to leng-1 do
    sd:=sd+sqr(list[i]-mean);
  sd:=sqrt(sd/leng);
end;


procedure retrieve_vsp_stars;//very simple database system  Restore VSP stars
var
  i,k,L,m,count              : integer;
  rstar,all_comp,hash : string ;
begin
  //Format:   '1180/17|000-BBN-795|AD_CMi|AM_CMi|000-BBN-792|000-BBN-793;......  First one is the check star'
  //           hashedposition|check|star1|star2|star3|star4;....

  if form_aavso1.abbrv_variable1.items.count=0 then exit;

  hash:=inttostr(round(head.ra0*2*180/pi))+'/'+inttostr(round(head.dec0*2*180/pi)); //very simple hash key. Not perfect at boundaries

  report_stars_short:=report_stars_short+report_stars;//combine the short one with the long one. The short one was written to an .ini and retrieved
  i:=pos(hash, report_stars_short);
  if i>0 then // restore
  begin
    with form_aavso1 do   //check mark variable

    k:=posex('|',report_stars_short,i+1); //: the end of the hash
    L:=posex(';',report_stars_short,k+1); //; the end of the entry

    all_comp:=copy(report_stars_short,k+1,L-k-1);//all comp stars

    //split all stars
    count:=0;
    k:=0;
    with form_aavso1 do   //find the comp star in abrv_comp1
    begin
      repeat
        m:=posex('|',all_comp,k+1);
        if m<>0 then
        begin
          rstar:=copy(all_comp,k+1,m-k-1);
          k:=m;
          inc(count)
        end
        else  //last control char should be ";"
          rstar:=copy(all_comp,k+1,999);//last entry

        if count=1 then
           abrv_check1.text:=rstar
        else
        if copy(rstar,1,1)='0' then //comp star
        begin
          for i:=0 to abrv_comp1.items.count-1 do
          begin
            if pos(copy(abrv_comp1.items[i],1,11),rstar)>0 then
              abrv_comp1.checked[i]:=true;
          end;
        end
        else //variable star
        for i:=0 to abbrv_variable1.items.count-1 do
        begin
          if pos(rstar, abbrv_variable1.items[i])>0 then
            abbrv_variable1.checked[i]:=true;
        end;
      until m=0;
    end;
  end
  else
  begin
    form_aavso1.abrv_check1.text:='';
  end;
end;


procedure store_vsp_stars(other_stars  : string); //simple database in settings key report_stars   Save VSP stars
var
   i,j: integer;
   hash : string;
begin
  //Format:   '1180/17|000-BBN-795|AD_CMi|AM_CMi|000-BBN-792|000-BBN-793;......  First one is the check star'
  //           hashedposition|check|star1|star2|star3|star4;....
  if length(other_stars)=0 then exit;
  hash:=inttostr(round(head.ra0*2*180/pi))+'/'+inttostr(round(head.dec0*2*180/pi)); //very simple hash key. Not perfect at boundaries
  i:=pos(hash, report_stars);
  if i<>0 then //already available
  begin
    j:=posex(';',report_stars,i); //find end of entry
    delete(report_stars,i,j-i+1); //delete entry
  end;

  report_stars_short:=hash+'|'+other_stars+';';
  report_stars:=report_stars+ report_stars_short;
  if length(report_stars)>10000 then report_stars:=copy(report_stars,200,10999);//limit size. Throw oldest part away.
end;


procedure QuickSort_records(var A: array of Tstarinfo; iLo, iHi: Integer) ;{ Fast quick sort. Sorts elements in the array A containing records with indices between lo and hi}
var
  Lo, Hi : integer;
  Pivot : double;
  T: Tstarinfo;
begin
  Lo := iLo;
  Hi := iHi;
  Pivot := A[(Lo + Hi) div 2].x;
  repeat
    while A[Lo].x < Pivot do Inc(Lo) ;
    while A[Hi].x > Pivot do Dec(Hi) ;
    if Lo <= Hi then
    begin {swap}
      T := A[Lo];
      A[Lo] := A[Hi];
      A[Hi] := T;
      Inc(Lo) ;
      Dec(Hi) ;
    end;
  until Lo > Hi;
  if Hi > iLo then QuickSort_records(A, iLo, Hi) ;  {executes itself recursively}
  if Lo < iHi then QuickSort_records(A, Lo, iHi) ;  {executes itself recursively}
end;


function clean_abbreviation(s: string; remove_underscore : boolean): string;
var
  space : integer;
begin
  space:= posex(' ',s,4);
  if space>0 then
    result:=copy(s,1,space-1)
  else
    result:=s;
  if remove_underscore then
    result:=stringreplace(result,'_',' ',[rfReplaceAll]);
end;


procedure get_info;//get settings
begin
  with form_aavso1 do
  begin
    obscode:=obscode1.text;
    delim_pos:=delimiter1.itemindex;
    baa_style:=baa_style1.checked;
    sort_alphabetically:=sort_alphabetically1.checked;
    apply_transformation:=apply_transformation1.checked;

    hjd_date:=hjd1.checked;
    ensemble_database:=gaia_ensemble1.checked;
    obstype:=obstype1.ItemIndex;
  end;
end;


function retrieve_documented_magnitude(use_array: boolean; filter,columnr: integer; s: string): double;//retrieve documented magnitude from the abbrv string or online VSP
var
  theindex,source  : integer;

                function retrieve_magnitude_local(sx : string): double;
                var
                  v,e,err : integer;
                  themagn : double;
                  s2 : string;

                begin //V magnitude
                  v:= posex(sx {V=},s,4);
                  if v>0 then
                  begin
                     v:=v+length(sx);
                     e:= posex('(',s,v); //style  000-BJX-707 V=7.84(0.05)
                     if e=0 then e:=199; //style  000-BJX-707 V=7.84 for manual selection

                     s2:=copy(s,v,e-v);
                     val(s2,themagn,err);
                     if err=0 then
                       result:=themagn
                     else
                     begin
                       result:=-99;
                       memo2_message('Error reading '+s+' magnitude in ' +s);
                     end;

                   end
                   else
                     result:=-99;
                 end;


begin
  result:=-99;
  if columnr<0 then
    exit;


  if ((vsp_vsx_list=nil){should not happen})  then
    source:=0 //mode manual star selection. Extract magnitude from from annotation text
  else
  begin
    if use_array then
       theindex:=ColumnTags[columnr+1] //Caption position is always one position higher then data
    else
      theindex:=stackmenu1.listview7.column[columnr+1].tag; //Caption position is always one position higher then data

    source:=vsp_vsx_list[theindex].source;//local, vsp,vsx
  end;

  if source=2 then //online vsp list. So a comparison star
  begin
    if ((filter=-1) or (filter=filter_V)) then //V
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].Vmag)
    else
    if filter =filter_R then  //Rc=Cousins red
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].Rmag)
    else
    if filter=filter_B then  //Blue
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].Bmag)
    else
    if filter=filter_U then  //Ultraviolet
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].Umag)
    else
    if filter=filter_I then //I magnitude
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].Imag)
    else
    if filter=filter_SI then  //SDSS-i
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].SImag)
    else
    if filter=filter_SR then //SDDS=r
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].SRmag)
    else
    if filter=filter_SG then //SDDS=g
      result:=strtofloat1(vsp[vsp_vsx_list[theindex].index].SGmag);

  end
  else
  if source=0 then //extract from annotation, local database or manual
  begin
    if ((filter=-1) or (filter=filter_V)) then //local variable
      result:=retrieve_magnitude_local('V=')//V magnitude
    else
    if filter=filter_B then  //get B magnitude
      result:=retrieve_magnitude_local('B=')
    else
    if filter=filter_R then  //get R magnitude
      result:=retrieve_magnitude_local('R=')
    else
    if filter=filter_I then  //get I magnitude
      result:=retrieve_magnitude_local('I=')
    else
    if filter=filter_SG then  //get SG magnitude
      result:=retrieve_magnitude_local('SG=')
    else
    if filter=filter_SR then  //get SR magnitude
      result:=retrieve_magnitude_local('SR=')
    else
    if filter=filter_SI then  //get SI magnitude
      result:=retrieve_magnitude_local('SI=')

  end;
end;


function find_correct_check_column : integer;
var
  i: integer;
  name_check : string;
begin
  result:=-99;//assume failure
  name_check:=form_aavso1.abrv_check1.text;
  if name_check='' then  exit;

  for i:=p_nr_norm to p_nr-1 do
    if ((frac((i-p_nr_norm)/3)=0) and (pos(name_check,ColumnTitles[i+1])>0)) then
    begin
      result:=i;
      exit;
    end;
end;

function get_checked(clb : Tchecklistbox) : Tinteger_array;
var
  i,j,count: integer;
  name_comp : string;
begin
  setlength(result,clb.count);
  count:=0;
  for j:=0 to clb.count-1 do
  begin
     if clb.Checked[j] then
     begin
       name_comp:=clb.items[j];

       //find the column
       for i:=p_nr_norm to p_nr-1 do
         if ( (frac((i-p_nr_norm)/3)=0) and (pos(name_comp,ColumnTitles[i+1])>0)) then  //captions are 1 position shifted
         begin
           result[count]:=i;
           inc(count);
           break;
         end;

       if count>=length(result) then
         break;
     end;
  end;
  setlength(result,count);
end;


procedure  process_comp_stars2; // Get colour_var1 and flux ratio for comp ensemble.
var
   i,count,icon_nr, c  : integer;
   abbrv_c             : string;
   comp_magn, flux_documented,flux,sum_flux_documented,
   standard_deviation, documented_comp_magn, ratio_average,sum_flux_measured            : double;
   ratios,flux_measured                                  : array of double;
   warning  : string;

begin
  setlength(comps_info,length(RowChecked));

  for c:=0 to high(RowChecked) do //go trough the rows
  begin
    warning:='';
    sum_flux_documented:=0;
    sum_flux_measured:=0;
    ratio_average:=0;
    count:=0;
    setlength(ratios,length(column_comps));
    setlength(flux_measured,length(column_comps));
    comps_info[c].valid:=false;//asumme failure

    if stackmenu1.listview7.Items.item[c].checked then
    begin
      for i:=0 to high(column_comps) do //go through the list of comps stars
      begin
        abbrv_c:=ColumnTitles[column_comps[i]+1];
        comp_magn:=SubItemDouble[c,column_comps[i]];
        if comp_magn>0 then //valid conversion string to float. Magnitude could be marked saturated only. SNR and flux are still measured if star is saturated.
        begin
          icon_nr:=SubItemImages[c];
          documented_comp_magn:=retrieve_documented_magnitude(true,icon_nr,column_comps[i], abbrv_c);//  retrieve the documented magnitude at passband used from the abbrev_comp string
          if documented_comp_magn<=0 then
          begin //COMP magnitude unknown. Most likely '?'
            if length(warning)<80 then
              warning:=warning+'Warning could not retrieve documented COMP magnitude for this filter. For Red and Sloan filters select AAVSO annotation online. For CV select in Gaia comp stars the local D50 or D80 or online Gaia BP and check mark Ensemble ...';
          end
          else
          begin //COMP magnitude known
            flux_documented:=power(10,(21-documented_comp_magn)/2.5);//21 is a bias
            flux:=SubItemDouble[c,column_comps[i]+2];

            if flux>0 then
            begin
              ratios[count]:=flux_documented/flux;//for standard deviation calculation
              flux_measured[count]:=flux_documented;//for standard deviation calculation

              sum_flux_documented:=sum_flux_documented+flux_documented;
              sum_flux_measured:=sum_flux_measured+flux;
              comps_info[c].valid:=true;//valid data

              inc(count);
            end;//valid flux
          end;
        end
        else
        begin
          warning:=warning+'Ignored invalid '+copy(abbrv_c,1,11)+'. ';
        end;
      end;//for loop going through comp stars

      comps_info[c].sum_flux_measured:=sum_flux_measured;
      comps_info[c].sum_flux_documented:=sum_flux_documented;

      if ((sum_flux_documented<>0) and (sum_flux_measured<>0)) then
      begin
        // Instrumental Δv := -2.5 * log10(Flux_v_var/∑Flux_v_comp)
        // Instrumental (b−v)var​ := -2.5 * log10(Flux_b_var / Flux_v_var)
        // Instrumental (b-v)comp := -2.5 * log10(∑Flux_b_comp / ∑Flux_v_comp)
        // Catalog Vcomp:= -2.5 * log10(∑(10^-0.4Vcatalog_comp))

        // Vvar​=Δv+(Tv_bv​⋅Tbv​⋅[(b−v)var​−(b−v)comp​])+Vcomp​
        // You can combine Δv+ Vcomp and write it as:
        // Vvar​= -2.5 * log10( Flux_v_var*∑(10^-0.4Vcatalog_comp)/∑Flux_v_comp)  +(Tv_bv​⋅Tbv​⋅[(b−v)var​−(b−v)comp​])

        //The ratio is defined as  ∑(10^-0.4Vcatalog_comp)/∑Flux_v_comp
        ratio_average:=sum_flux_documented/sum_flux_measured; // So the mean of all comp stars.  Magnitude_measured:= 21- ln(ratio*flux_measured)*2.5/ln(10)

        comps_info[c].valid:=true;

        //now calculate the standard deviation. So the weighted difference between the COMP stars in one image
        //Standard deviation so noise has to combine the uncertainties quadratically. The reason that a star ensemble has a lower standard deviation then a single comparison star is that
        //the signal is averaged. So the total noise of an ensemble of four equal star would be
        //σ_total= ( (0.25σ)^2 + (0.25σ)^2+ (0.25σ)^2+ (0.25^σ)^2 )^0.5  equals  σ/2.
        //This doesn't happen when you use the ensemble mzero value for measuring the check star.
        //For a standard deviation so noise calculation either subtraction or addition you have to combine the uncertainties quadratically.
        //The standard deviation of the check measurement result is higher and equal to σ_total= (σ_check^2 + σ_ensemble^2)^0.5

        standard_deviation:=0;
        for i:=0 to count-1 do
           standard_deviation:=standard_deviation+ sqr((flux_measured[i]/sum_flux_documented)*(ratio_average-ratios[i]));//flux_measured[i] is the weight factor base on flux

        standard_deviation:=2.5/ln(10)*sqrt(standard_deviation);
      end
      else
      begin
        ratio_average:=999;
        comps_info[c].valid:=false;
        standard_deviation:=0;
      end;
    end;

    comps_info[c].ratio:=ratio_average;
    comps_info[c].sd_comp:=standard_deviation;
    comps_info[c].documented_comp_magn:=documented_comp_magn;
    comps_info[c].icon:=SubItemImages[c];//just extra
    comps_info[c].warning:=warning;
  end;//row loop
end;


procedure work_on_comp_stars;
var
  c, count,icon_nr                   : integer;
  mean_sd_comp,b_mag, v_mag, r_mag,i_mag, sg_mag,sr_mag,si_mag    : double;
  mess,warning                           : string;

begin
  count:=0;
  mean_sd_comp:=0;

  if length(column_comps)=0 then
  begin
    form_aavso1.sigma_mzero1.caption:='No comparison star selected.';
    exit;
  end
  else
  form_aavso1.sigma_mzero1.caption:='';

  b_mag:=-99;
  v_mag:=-99;
  r_mag:=-99;
  i_mag:=-99;
  sg_mag:=-99;
  sr_mag:=-99;
  si_mag:=-99;

  process_comp_stars2;//process the multiple comp stars and put in comps_info array


  with stackmenu1 do
  begin
    for c:=0 to high(RowChecked) do
    begin
      if comps_info[c].valid then //get the measured magnitude, one for each filter
      begin
        warning:='';
        mean_sd_comp:=mean_sd_comp+comps_info[c].sd_comp;//sum the sd_comp (weighted standard deviation of the comp stars between them) of each image to calculate an average
        inc(count);

        icon_nr:=SubItemImages[c];

        case icon_nr of
           {blue} filter_B:   if b_mag<0 then  b_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude for one image only
                  filter_V:   if v_mag<0 then  v_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude  for one image only
           {red}  filter_R  :if r_mag<0 then  r_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude  for one image only
           {I}    filter_I  :if i_mag<0 then  i_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude  for one image only
           {sg}   filter_SG  :if sg_mag<0 then  sg_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude  for one image only
           {SR}   filter_SR  :if sr_mag<0 then  sr_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude for one image only
           {SI}   filter_SI  :if si_mag<0 then  si_mag:=21- ln(comps_info[c].ratio*comps_info[c].sum_flux_measured)*2.5/ln(10); //convert flux to magnitude for one image only
        end;//case
      end //valid data
      else
        warning:=comps_info[c].warning;
    end;
  end;

  mess:='Comp';
  if ((b_mag>-99) and (v_mag>-99)) then mess:=mess+' b-v:='+floattostr3(b_mag-v_mag);
  if ((v_mag>-99) and (r_mag>-99)) then mess:=mess+' v-r:='+floattostr3(v_mag-r_mag);
  if ((r_mag>-99) and (i_mag>-99)) then mess:=mess+' r-i:='+floattostr3(r_mag-i_mag);
  if ((sg_mag>-99) and (sr_mag>-99)) then mess:=mess+' sg-sr:='+floattostr3(sg_mag-sr_mag);
  if ((sr_mag>-99) and (si_mag>-99)) then mess:=mess+' sr-si:='+floattostr3(sr_mag-si_mag);


  if count>0 then
  begin
    if length(column_comps)=1 then
      form_aavso1.sigma_mzero1.caption:=mess + ', single comparison star.'
    else
      form_aavso1.sigma_mzero1.caption:=mess+' σ='+floattostrF(mean_sd_comp/count,FFfixed,0,4)+', weighted between '+inttostr(length(column_comps))+' ensemble stars.'  //  Weighted noise between the comp star(s)
  end
  else
  begin
    if warning='' then
      form_aavso1.sigma_mzero1.caption:='Saturated/No comparison magnitude(s) available.'
    else
      form_aavso1.sigma_mzero1.caption:=warning;
  end;
end;


procedure retrieve_ra_dec(columnr: integer; out ra,dec:double);//retrieve from database arrays using the .tag
var
  theindex : integer;
begin
  try
    theindex:=ColumnTags[columnr+1];
    ra:=vsp_vsx_list[theindex].ra;
    dec:=vsp_vsx_list[theindex].dec;
   // memo2_message('column:  '+inttostr(columnr)+',    index:  '+inttostr(theindex)+',    '+ floattostr(ra*180/pi)+',    '+floattostr(dec*180/pi)+',  '+ stackmenu1.listview7.column[columnr+1].caption);//testing
  except;
  end;
end;


procedure annotate_star_of_column(columnCheck : integer; column_V,column_comps : Tinteger_array);
var
  i,indx      : integer;
begin
  if head.cd1_1=0 then exit;

  indx:=0;
  with mainform1 do
  begin
    for i:=high(fshapes) downto 0 do //remove markers
      fshapes[i].shape.free;//essential
    setlength(fshapes,0);

    try
      if columnCheck>0 then //valid
      begin
        mainform1.GenerateShapes(indx,100,100,3 {penwidth},stSquare, clLime,'Check');
        inc(indx);
        retrieve_ra_dec(columnCheck,fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec);
        celestial_to_pixel(head, fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec,true, fshapes[high(fshapes)].fitsX,fshapes[high(fshapes)].fitsY); {ra,dec to shape.fitsX,shape.fitsY}
      end;

      if ((length(column_V)>0) and (head.cd1_1<>0)) then //valid
      begin
        for i:=0 to high(column_V) do
        begin
          //memo2_message(stackmenu1.listview7.Column[column_V[i]+1].Caption);  //testing
          mainform1.GenerateShapes(indx,100,100,3 {penwidth},stEllipse, clLime,'Var'+inttostr(i));
          inc(indx);
          retrieve_ra_dec(column_V[i],fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec);
          celestial_to_pixel(head, fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec,true, fshapes[high(fshapes)].fitsX,fshapes[high(fshapes)].fitsY); {ra,dec to shape.fitsX,shape.fitsY}
        end;
      end;


      if ((length(column_Comps)>0) and (head.cd1_1<>0)) then //valid
      begin
        for i:=0 to high(column_Comps) do
        begin
          //memo2_message(stackmenu1.listview7.Column[column_comps[i]+1].Caption);  //testing
          mainform1.GenerateShapes(indx,100,100,3 {penwidth},stDiamond, clLime,'Comp'+inttostr(i));
          inc(indx);
          retrieve_ra_dec(column_Comps[i],fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec);
          celestial_to_pixel(head, fshapes[high(fshapes)].ra,fshapes[high(fshapes)].dec,true, fshapes[high(fshapes)].fitsX,fshapes[high(fshapes)].fitsY); {ra,dec to shape.fitsX,shape.fitsY}
        end;
      end;

      for i:=0 to high(fshapes) do
        show_marker_shape(FShapes[i].shape,9 {no change},40,40,10,FShapes[i].fitsX, FShapes[i].fitsY);

    except
    end;
  end;
end;


function get_filternr(c : integer): integer;//retrieve a filter number from the list
var
   icon_nr : integer;
begin
  icon_nr:=SubItemImages[c];
  case icon_nr of
           filter_R: result:=24;//R
            filter_V: result:=1;//V or TG
            filter_B: result:=2;// B;
            filter_I:result:=28;//I FILTER
            filter_SI:result:=21;//SDSS-i
            filter_SR:result:=22;//SDSS-r
            filter_SG:result:=23;//SDSS-g
        else
          result:=4; //gray
  end;//case
end;


procedure calc_star_colour(columnr : integer);//calculate the b-v, v-r, sg-sr,sr-si. Output is array color_info
var
  fluxB,fluxV,exposuretimeB,exposuretimeV, exposure_correction,dateB,dateV,diff,b_v_var,b_v_comp,best_diff   : double;
  k, closest_image  : Integer;

       procedure find_colour(bluer,redder: integer);// Brute-force search: compare every green with every blue julian day
       var
         i,j: integer;
       begin
         for i:=0 to high(RowChecked) do {retrieve data from listview}
         begin
           if RowChecked[i] then
           begin
             if  SubItemImages[i]=redder then //V filter
             begin
               dateV:=SubItemDouble[i,P_jd_mid];//in julian days
               closest_image:=-1;
               best_diff:=99999999999;
               for j:=0 to high(RowChecked) do {retrieve data from listview}
               if ((i<>j) and (RowChecked[j])) then  //(i<>j) is not required but makes it a tiny amount faster
               begin
                 if  SubItemImages[j]=bluer then //B filter
                 begin
                   dateB:=SubItemDouble[j,P_jd_mid];// date in julian days

                   Diff := abs(dateV-dateB)*24*3600; //difference in seconds, B before V
                   if abs(Diff)<best_diff then
                   begin
                     best_diff:=abs(diff);
                     closest_image:=j;
                   end;

                 if closest_image>-1 then
                 begin
                   fluxB:=SubItemDouble[j,columnr+2];
                   fluxV:=SubItemDouble[i,columnr+2];

                   if ((fluxB>0) and (fluxV>0) and
                       (comps_info[j].valid) and //get ratioB from comp stars
                       (comps_info[i].valid)) then //get ratioV from comp stars

                   begin
                     exposuretimeB:=SubItemDouble[j,P_exposure];
                     exposuretimeV:=SubItemDouble[i,P_exposure];

                     if exposuretimeB<>0 then
                       exposure_correction:=exposuretimeV/exposuretimeB  //correction for different exposure times.
                     else
                       exposure_correction:=1;//case the exposure time is unknown and zero

                     //Instrumental (b−v)var​ := -2.5 * log10(Flux_b_var / Flux_v_var)    equals   -2.5 * log10(Flux_b_var) -( -2.5 * log10(Flux_v_var))
                     //Instrumental (b-v)comp := -2.5 * log10(∑Flux_b_comp / ∑Flux_v_comp)
                     b_v_var:= ln(fluxB*exposure_correction/fluxV)*-2.5/ln(10); //convert var flux to magnitude using
                     b_v_comp:=ln(comps_info[j].sum_flux_measured {b} *exposure_correction/(comps_info[i].sum_flux_measured {v}))*-2.5/ln(10);

                     case bluer of
                               filter_B:begin   //colour(2,1);  Find B and V
                                   color_info[i].b_v_var:= b_v_var;
                                   color_info[i].b_v_comp:=b_v_comp;
                                   color_info[j].b_v_var:= b_v_var; //store in both images b-v
                                   color_info[j].b_v_comp:=b_v_comp;
                                 end;
                               filter_V:begin //colour(1,24);   Find V and R
                                   color_info[i].v_r_var:= b_v_var;
                                   color_info[i].v_r_comp:=b_v_comp;
                                   color_info[j].v_r_var:= b_v_var;
                                   color_info[j].v_r_comp:=b_v_comp;
                                 end;
                              filter_R:begin //colour(24,28);  Find R and I
                                   color_info[i].r_i_var:= b_v_var;
                                   color_info[i].r_i_comp:=b_v_comp;
                                   color_info[j].r_i_var:= b_v_var;
                                   color_info[j].r_i_comp:=b_v_comp;
                                 end;
                               filter_SG:begin  //(23,22);  Find SG and SR
                                   color_info[i].sg_sr_var:= b_v_var;
                                   color_info[i].sg_sr_comp:=b_v_comp;
                                   color_info[j].sg_sr_var:= b_v_var;
                                   color_info[j].sg_sr_comp:=b_v_comp;
                                 end;
                               filter_SR:begin //colour(22,21);  Find SR and SI
                                   color_info[i].sr_si_var:= b_v_var;
                                   color_info[i].sr_si_comp:=b_v_comp;
                                   color_info[j].sr_si_var:= b_v_var;
                                   color_info[j].sr_si_comp:=b_v_comp;
                                 end;
                          end;//case
                    end;//flox okay
                   end; //closest imagec found
                 end;//blue
               end;//if RowChecked[j] then

             end;//correct icon
           end;//if RowChecked[i] then
         end; //for i loop
       end;//procedure

begin

  color_info:=nil;
  setlength(color_info,length(RowChecked));
  for k:=0 to high(RowChecked) do //reset values
  begin
    color_info[k].b_v_var:=-99;
    color_info[k].v_r_var:=-99;
    color_info[k].r_i_var:=-99;
    color_info[k].sg_sr_var:=-99;
    color_info[k].sr_si_var:=-99;

    color_info[k].b_v_comp:=-99;
    color_info[k].v_r_comp:=-99;
    color_info[k].r_i_comp:=-99;
    color_info[k].sg_sr_comp:=-99;
    color_info[k].sr_si_comp:=-99;
  end;

  with form_aavso1 do
  begin
    find_colour(2,1);    //Find B and V image with closest Julian day. Brute-force search: compare every green with every blue julian day
    find_colour(1,24);   //Find V and R image with closest Julian day. Brute-force search: compare every green with every blue julian day
    find_colour(24,28);  //Find R and I image with closest Julian day. Brute-force search: compare every green with every blue julian day
    find_colour(23,22);  //Find SG and SR image with closest Julian day. Brute-force search: compare every green with every blue julian day
    find_colour(22,21);  //Find SR and SI image with closest Julian day. Brute-force search: compare every green with every blue julian day
  end;//form_aavso1
end;


procedure plot_graph; {plot curve}
var
  x1,y1,c,textp1,textp2,textp3,textp4, nrmarkX, nrmarkY,date_column,count_v,count_b,count_r,count_i, count_sg,count_si, count_sr,k,icon_nr,i,vars_end,x,y,index,fc,countdelta, m,counter : integer;
  scale,range, dummy,flux,magn_gaia,
  check_doc_magB,check_doc_magR, check_doc_magV, check_doc_magI,
  check_doc_magSG, check_doc_magSR, check_doc_magSI,
  Bcorrection,Vcorrection,Rcorrection, Icorrection,
  SGcorrection,SRcorrection,SIcorrection,
  checkmeanB,checkmeanV,checkmeanR,checkmeanI,checkmeanSG,checkmeanSR,checkmeanSI,
  b_v_check, v_r_check, r_i_check,
  sg_sr_check, sr_si_check,
  b_v_comp, v_r_comp, r_i_comp,
  sg_sr_comp, sr_si_comp,
  average_var_magn,jb,jv,jr,ji,sg,sr,si  : double;
  text1,text2, date_format, abbrv_var,
  Bcorrectionstr,Vcorrectionstr,Rcorrectionstr,Icorrectionstr,
  SGcorrectionstr,SRcorrectionstr,SIcorrectionstr,var_colours : string;
  bmp: TBitmap;
  data  : array of array of double;

  listcheck_v, listcheck_b, listcheck_r, listcheck_i, listcheck_sg, listcheck_sr, listcheck_si : array of double;
  filtercolor : array of tcolor;
  gaia_based,new_colour, color_used{,bv_pair,vr_pair,gr_pair,ri_pair} : boolean;
  color_list : array[0..7] of tcolor;
  message: string;
const
  len=3;

      procedure accumulate_listcheck(icon: integer; mag: double);
      begin
        magn_max:=max(magn_max,mag);
        magn_min:=min(magn_min,mag);
        case icon of   filter_R: begin listcheck_r[count_r]:= mag; inc(count_r);  end;//Red, R, Rc
                       filter_V: begin listcheck_v[count_v]:= mag; inc(count_v);  end;//TG or V
                       filter_B: begin listcheck_b[count_b]:= mag; inc(count_b);  end;//Blue
                       filter_I: begin listcheck_i[count_i]:= mag; inc(count_i);  end;//I FILTER
                       filter_SI: begin listcheck_si[count_si]:= mag; inc(count_si);  end;//SDSS-i
                       filter_SR: begin listcheck_sr[count_sr]:= mag; inc(count_sr);  end;//SDSS-r
                       filter_SG: begin listcheck_sg[count_sg]:= mag; inc(count_sg);  end;//SDSS-g

        end;
      end;
      procedure plot_point(x,y,tolerance:integer);
      begin
         if ((x>0) and (y>0) and (x<=w) and( y<=h)) then
         begin
           bmp.canvas.Ellipse(x-len,y-len,x+1+len,y+1+len);{circle, the y+1,x+1 are essential to center the circle(ellipse) at the middle of a pixel. Otherwise center is 0.5,0.5 pixel wrong in x, y}

           if tolerance>0 then
           begin
             bmp.canvas.moveto(x,y-tolerance);
             bmp.canvas.lineto(x,y+tolerance);

             bmp.canvas.moveto(x-len+1,y-tolerance);
             bmp.canvas.lineto(x+len,y-tolerance);

             bmp.canvas.moveto(x-len+1,y+tolerance);
             bmp.canvas.lineto(x+len,y+tolerance);
           end;
         end;
      end;

      procedure plot_line_and_point(new_colour: boolean; x,y,tolerance:integer);
      begin
         if ((x>0) and (y>0) and (x<=w) and( y<=h)) then
         begin
           if new_colour then
             bmp.canvas.moveto(x,y)
           else
             bmp.canvas.lineto(x,y);

           bmp.canvas.Ellipse(x-len,y-len,x+1+len,y+1+len);{circle, the y+1,x+1 are essential to center the circle(ellipse) at the middle of a pixel. Otherwise center is 0.5,0.5 pixel wrong in x, y}

           if tolerance>0 then
           begin
             bmp.canvas.moveto(x,y-tolerance);
             bmp.canvas.lineto(x,y+tolerance);

             bmp.canvas.moveto(x-len+1,y-tolerance);
             bmp.canvas.lineto(x+len,y-tolerance);

             bmp.canvas.moveto(x-len+1,y+tolerance);
             bmp.canvas.lineto(x+len,y+tolerance);

             bmp.canvas.moveto(x,y);
           end;
         end;
      end;


      procedure plot_square(x,y,tolerance:integer);
      begin
         if ((x>0) and (y>0) and (x<=w) and( y<=h)) then
         begin
           bmp.canvas.Rectangle(x-len,y-len,x+1+len,y+1+len);{circle, the y+1,x+1 are essential to center the circle(ellipse) at the middle of a pixel. Otherwise center is 0.5,0.5 pixel wrong in x, y}

           if tolerance>0 then
           begin
             bmp.canvas.moveto(x,y-tolerance);
             bmp.canvas.lineto(x,y+tolerance);

             bmp.canvas.moveto(x-len+1,y-tolerance);
             bmp.canvas.lineto(x+len,y-tolerance);

             bmp.canvas.moveto(x-len+1,y+tolerance);
             bmp.canvas.lineto(x+len,y+tolerance);
           end;
         end;
      end;
      procedure plot_Xsign(x,y,tolerance:integer);
      begin
         if ((x>0) and (y>0) and (x<=w) and( y<=h)) then
         begin
           bmp.canvas.moveto(x-len,y-len);
           bmp.canvas.lineto(x+len,y+len);
           bmp.canvas.moveto(x-len,y+len);
           bmp.canvas.lineto(x+len,y-len);

           if tolerance>0 then
           begin
             bmp.canvas.moveto(x,y-tolerance);
             bmp.canvas.lineto(x,y+tolerance);

             bmp.canvas.moveto(x-len+1,y-tolerance);
             bmp.canvas.lineto(x+len,y-tolerance);

             bmp.canvas.moveto(x-len+1,y+tolerance);
             bmp.canvas.lineto(x+len,y+tolerance);
           end;
         end;
      end;
begin
  if ((head.naxis=0) or (form_aavso1=nil))  then exit;

  jd_min:=+9999999;
  jd_max:=-9999999 ;
  magn_min:=99;
  magn_max:=0;

  if form_aavso1.hjd1.Checked then
  begin
    date_format:='HJD';
    date_column:=P_jd_helio;
  end
  else
  begin
    date_format:='JD (mid)';
    date_column:=P_jd_mid;
  end;

  w:=max(form_aavso1.Image_photometry1.width,(len*2)*length(RowChecked));{make graph large enough for all points}
  h:=max(100,form_aavso1.Image_photometry1.height);
  bspace:=3*mainform1.image1.Canvas.textheight('T');{border space graph. Also for 4k with "make everything bigger"}
  wtext:=mainform1.image1.Canvas.textwidth('12.3456');

  column_vars:=get_checked(form_aavso1.abbrv_variable1); //fill the column_comp array
  column_check:=find_correct_check_column;
  column_comps:=get_checked(form_aavso1.abrv_comp1); //fill the column_comp array

  work_on_comp_stars;

  if stackmenu1.measuring_method1.itemindex>0  then //<> manual mode
    annotate_star_of_column(column_check,column_vars,column_comps);

  for m:=0 to length(photometry_stdev)-1 do photometry_stdev[m]:=0;// clear


  setlength(data,2+length(column_vars)+length(column_comps), length(RowChecked));//In case the length is set to a larger length than the current one, the new elements are zeroed out for a dynamic array. See https://www.freepascal.org/docs-html/rtl/system/setlength.html.
  setlength(listcheck_v,length(data[0]));//list with magnitudes check star
  setlength(listcheck_b,length(data[0]));//list with magnitudes check star
  setlength(listcheck_r,length(data[0]));//list with magnitudes check star
  setlength(listcheck_i,length(data[0]));//list with magnitudes check star
  setlength(listcheck_sg,length(data[0]));//list with magnitudes check star
  setlength(listcheck_sr,length(data[0]));//list with magnitudes check star
  setlength(listcheck_si,length(data[0]));//list with magnitudes check star


  setlength(filtercolor,length(data[0]));//list filter colors
  count_r:=0;//Johnson & Cousins counts
  count_v:=0;
  count_b:=0;
  count_i:=0;
  count_sg:=0;//sloan counts
  count_sr:=0;
  count_si:=0;
  countdelta:=0;

  if length(column_vars)>0 then
    abbrv_var:=clean_abbreviation(ColumnTitles[column_vars[0]+1],true) //caption are shifted one
  else
     abbrv_var:='';

  with stackmenu1 do
  if ((form_aavso1.gaia_ensemble1.Checked) or (length(column_comps)=0))  then
  begin
    gaia_based:=true;
    for c:=0 to high(RowChecked) do {retrieve data from listview}
    begin
      if RowChecked[c] then
      begin
        dummy:=SubItemDouble[c,date_column];
        if dummy>0 then
        begin
          data[0,c]:=dummy;
          jd_max:=max(jd_max,data[0,c]);
          jd_min:=min(jd_min,data[0,c]);
        end;

        if column_check>0 then
        begin
          dummy:=SubItemDouble[c,column_check];
          if dummy>0 then
          begin
            data[1,c]:=dummy;
            accumulate_listcheck(SubItemImages[c], data[1,c]);
//            magn_max:=max(magn_max,data[1,c]);
  //          magn_min:=min(magn_min,data[1,c]);
//            case SubItemImages[c] of   24: begin listcheck_r[count_r]:= data[1,c]; inc(count_r);  end;//Red
  //                                      1: begin listcheck_v[count_v]:= data[1,c]; inc(count_v);  end;//TG or V
    //                                    2: begin listcheck_b[count_b]:= data[1,c]; inc(count_b);  end;//Blue
      //                                  28:begin listcheck_i[count_i]:= data[1,c]; inc(count_i);  end;//I FILTER
        //                                21:begin listcheck_si[count_si]:= data[1,c]; inc(count_si);  end;//SDSS-i
          //                              22:begin listcheck_sr[count_sr]:= data[1,c]; inc(count_sr);  end;//SDSS-r
            //                            23:begin listcheck_sg[count_sg]:= data[1,c]; inc(count_sg);  end;//SDSS-g
           // end;//case
          end;
        end;

        //data[0,?]  JD day of file ?
        //data[1,?]  Check of file 2
        //data[2,?]  Var1 of file ?
        //data[3,?]  Var2 of file ?
        // ....
        //data[vars_end,?] Comp1 of file ?
        //data[vars_end+1,?] Comp2 of of file ?
        //....

        for k:=0 to high(column_vars) do //add var star(s)
        begin
          dummy:=SubItemDouble[c,column_vars[k]];{magnitude var star}
          if dummy>0 then
          begin
            data[2+k,c]:=dummy;
            magn_max:=max(magn_max,data[2+k,c]);
            magn_min:=min(magn_min,data[2+k,c]);
          end;
        end;

        vars_end:=2+length(column_vars);
        for k:=0 to high(column_comps) do //add comp star(s)
        begin
          dummy:=SubItemDouble[c,column_comps[k]];{comparison star}
          if dummy>0 then
          begin
            data[vars_end+k,c]:=dummy;
            magn_max:=max(magn_max,data[vars_end+k,c]);
            magn_min:=min(magn_min,data[vars_end+k,c]);
          end;
        end;

      end; //listview checked
      icon_nr:=SubItemImages[c];
    end;
  end
  else
  begin //use comp stars, and convert flux to magnitudes
    gaia_based:=false;
    for c:=0 to high(RowChecked) do {retrieve data from listview}
    begin
      if RowChecked[c] then
      begin
        if comps_info[c].valid then//valid comp star(s)
        begin
          dummy:=SubItemDouble[c,date_column];{date column}
          if dummy>0 then
          begin
            data[0,c]:=dummy;
            jd_max:=max(jd_max,data[0,c]);
            jd_min:=min(jd_min,data[0,c]);
          end;

          if column_check>0 then
          begin
            magn_gaia:=SubItemDouble[c,column_check];{Gaia based magnitude}
            flux:=SubItemDouble[c,column_check+2];{chk star flux}

            if ((magn_gaia>0) and (flux>0) and (comps_info[c].ratio<>0)) then  //flux is still measured if magn is saturated
            begin
              data[1,c]:= 21- ln(comps_info[c].ratio*flux)*2.5/ln(10); //convert flux to magnitude
              accumulate_listcheck(SubItemImages[c], data[1,c]);

//              magn_max:=max(magn_max,data[1,c]);
//              magn_min:=min(magn_min,data[1,c]);
//              case SubItemImages[c] of   24: begin listcheck_r[count_r]:= data[1,c]; inc(count_r);  end;//R, Rc
  //                                        1: begin listcheck_v[count_v]:= data[1,c]; inc(count_v);  end;//TG or V
//                                          2: begin listcheck_b[count_b]:= data[1,c]; inc(count_b);  end;//Blue
  //                                       28: begin listcheck_i[count_i]:= data[1,c]; inc(count_i);  end;//I FILTER
    //                                     21: begin listcheck_si[count_si]:= data[1,c]; inc(count_si);  end;//SDSS-i
      //                                   22: begin listcheck_sr[count_sr]:= data[1,c]; inc(count_sr);  end;//SDSS-r
        //                                 23: begin listcheck_sg[count_sg]:= data[1,c]; inc(count_sg);  end;//SDSS-g

         //     end;//case
            end;
          end;

          for k:=0 to high(column_vars) do //add var star(s)
          begin
            magn_gaia:=SubItemDouble[c,column_vars[k]];{Gaia based magnitude}
            flux:=SubItemDouble[c,column_vars[k]+2];{var star flux}

            if ((magn_gaia>0) and (flux>0)) then  //flux is still measured if magn is saturated
            begin
              data[2+k,c]:= 21- ln(comps_info[c].ratio*flux)*2.5/ln(10); //convert flux to magnitude
              magn_max:=max(magn_max,data[2+k,c]);
              magn_min:=min(magn_min,data[2+k,c]);
            end;
          end;

          //data[0,?]  JD day of file ?
          //data[1,?]  Check of file 2
          //data[2,?]  Var1 of file ?
          //data[3,?]  Var2 of file ?
          // ....
          //data[vars_end,?] Comp1 of file ?
          //data[vars_end+1,?] Comp2 of of file ?
          //....
          vars_end:=2+length(column_vars);
          for k:=0 to high(column_comps) do //add comp star(s)
          begin
            magn_gaia:=SubItemDouble[c,column_comps[k]];{Gaia based magnitude}
            flux:=SubItemDouble[c,column_comps[k]+2];{var star flux}

            if ((magn_gaia>0) and (flux>0)) then  //flux is still measured if magn is saturated
            begin
              data[vars_end+k,c]:= 21- ln(comps_info[c].ratio*flux)*2.5/ln(10); //convert flux to magnitude
              magn_max:=max(magn_max,data[vars_end+k,c]);
              magn_min:=min(magn_min,data[vars_end+k,c]);
            end;
          end;

          inc(countdelta);
        end; //valid comp star(s)
      end;
    end;
  end; //use comp stars, and convert flux to magnitudes


  //'#Transf corr B = Tb_bv * Tbv *((b-v) - (B-V)),   Transf corr V = Tv_bv * Tbv *((b-v) - (B-V)),   Transf corr R = Tr_vr * Tvr *((v-r) - (V-R))'+#13+#10
  if count_b>0 then
  begin
    calc_sd_and_mean(listcheck_b, count_b{counter},{var}photometry_stdev[2], checkmeanB);// calculate sd and mean of an array of doubles}
    check_doc_magb:=retrieve_documented_magnitude(true,2,column_check, ColumnTitles[column_check+1]);
  end;
  if count_v>0 then
  begin
    calc_sd_and_mean(listcheck_v, count_v{counter},{var}photometry_stdev[1], checkmeanV);// calculate sd and mean of an array of doubles}
    check_doc_magV:=retrieve_documented_magnitude(true,1,column_check, ColumnTitles[column_check+1]);
  end;
  if count_r>0 then
  begin
    calc_sd_and_mean(listcheck_r, count_r{counter},{var}photometry_stdev[24], checkmeanR);// calculate sd and mean of an array of doubles}
    check_doc_magR:=retrieve_documented_magnitude(true,24,column_check, ColumnTitles[column_check+1]);
  end;

  if count_i>0 then
  begin
    calc_sd_and_mean(listcheck_i, count_i{counter},{var}photometry_stdev[28], checkmeanI);// calculate sd and mean of an array of doubles}
    check_doc_magI:=retrieve_documented_magnitude(true,28,column_check, ColumnTitles[column_check+1]);
  end;
  if count_sg>0 then
  begin
    calc_sd_and_mean(listcheck_sg, count_sg{counter},{var}photometry_stdev[23], checkmeanSG);// calculate sd and mean of an array of doubles}
    check_doc_magSG:=retrieve_documented_magnitude(true,23,column_check, ColumnTitles[column_check+1]);
  end;
  if count_sr>0 then
  begin
    calc_sd_and_mean(listcheck_sr, count_sr{counter},{var}photometry_stdev[22], checkmeanSR);// calculate sd and mean of an array of doubles}
    check_doc_magSR:=retrieve_documented_magnitude(true,22,column_check, ColumnTitles[column_check+1]);
  end;
  if count_si>0 then
  begin
    calc_sd_and_mean(listcheck_si, count_si{counter},{var}photometry_stdev[21], checkmeanSI);// calculate sd and mean of an array of doubles}
    check_doc_magSI:=retrieve_documented_magnitude(true,21,column_check, ColumnTitles[column_check+1]);
  end;



  Bcorrectionstr:='';
  Vcorrectionstr:='';
  Rcorrectionstr:='';
  SGcorrectionstr:='';
  SRcorrectionstr:='';
  SIcorrectionstr:='';

  if countdelta>0 then //Comp stars. B_V and v_r are known
  begin
    if column_check>0 then
    begin
       calc_star_colour(column_check);//calculate the b-v of the check star

       b_v_check:=-99; //-99 can be store exactly in a double and used in comparison.
       v_r_check:=-99;
       r_i_check:=-99;
       sg_sr_check:=-99;
       sr_si_check:=-99;

       b_v_comp:=-99;
       v_r_comp:=-99;
       r_i_comp:=-99;
       sg_sr_comp:=-99;
       sr_si_comp:=-99;

       for i:=0 to high(color_info) do  //Keep it simple,just find  one valid pair in the list. Check and comp star b-v should be reasonable constant
       begin

         if color_info[i].b_v_var<>-99 then b_v_check:=color_info[i].b_v_var;//since procedure get_bv_var was fed with check colum, this is valid
         if color_info[i].b_v_comp<>-99 then b_v_comp:=color_info[i].b_v_comp;
         if color_info[i].v_r_var<>-99 then  v_r_check:=color_info[i].v_r_var;//since procedure get_bv_var was fed with check colum, this is valid
         if color_info[i].v_r_comp<>-99 then  v_r_comp:=color_info[i].v_r_comp;
         if color_info[i].r_i_var<>-99 then  r_i_check:=color_info[i].r_i_var;//since procedure get_bv_var was fed with check colum, this is valid
         if color_info[i].r_i_comp<>-99 then r_i_comp:=color_info[i].r_i_comp;

         if color_info[i].sg_sr_var<>-99 then  sg_sr_check:=color_info[i].sg_sr_var;//since procedure get_bv_var was fed with check colum, this is valid
         if color_info[i].sg_sr_comp<>-99 then sg_sr_comp:=color_info[i].sg_sr_comp;
         if color_info[i].sr_si_var<>-99 then  sr_si_check:=color_info[i].sr_si_var;//since procedure get_bv_var was fed with check colum, this is valid
         if color_info[i].sr_si_comp<>-99 then sr_si_comp:=color_info[i].sr_si_comp;
       end;


       // B-V block — B and V corrections from B-V pair
       if ((b_v_check<>-99) and (b_v_comp<>-99)) then
       begin
         Bcorrection:= strtofloat2(Tb_bvSTR) * strtofloat2(TbvSTR) * (b_v_check - b_v_comp);
         Vcorrection:= strtofloat2(Tv_bvSTR) * strtofloat2(TbvSTR) * (b_v_check - b_v_comp);
         Bcorrectionstr:=', transformed b-B='+floattostrF(checkmeanB-check_doc_magB+Bcorrection,ffFixed,0,3);
         Vcorrectionstr:=', transformed v-V='+floattostrF(checkmeanV-check_doc_magV+Vcorrection,ffFixed,0,3)+' (B-V pair)';
       end
       else
         if b_v_comp=-99 then begin Bcorrectionstr:=', no sequential b & v pairs'; Vcorrectionstr:=Bcorrectionstr; end;

       // V-R block — only set Vcorrection if not already set from B-V pair
       //             always set Rcorrection since R has no other source yet
       if ((v_r_check<>-99) and (v_r_comp<>-99)) then
       begin
         Rcorrection:= strtofloat2(Tr_vrSTR) * strtofloat2(TvrSTR) * (v_r_check - v_r_comp);
         Rcorrectionstr:=', transformed r-R='+floattostrF(checkmeanR-check_doc_magR+Rcorrection,ffFixed,0,3);
         if copy(Vcorrectionstr,3,1)='n' then  // ', no sequential b & v pairs'.   Only use V-R for V if B-V was not available
         begin
           Vcorrection:= strtofloat2(Tv_vrSTR) * strtofloat2(TvrSTR) * (v_r_check - v_r_comp);
           Vcorrectionstr:=', transformed v-V='+floattostrF(checkmeanV-check_doc_magV+Vcorrection,ffFixed,0,3)+' (V-R pair)';
         end;
       end
       else
         if v_r_comp=-99 then Rcorrectionstr:=', no sequential v & r pairs';

       // R-I block — only set Rcorrection if not already set from V-R pair
       if ((r_i_check<>-99) and (r_i_comp<>-99)) then
       begin
         Icorrection:= strtofloat2(Ti_riSTR) * strtofloat2(TriSTR) * (r_i_check - r_i_comp);
         Icorrectionstr:=', transformed i-I='+floattostrF(checkmeanI-check_doc_magI+Icorrection,ffFixed,0,3);
         if copy(Rcorrectionstr,3,1)='n' then  // only use R-I for R if V-R was not available
         begin
           Rcorrection:= strtofloat2(Tr_riSTR) * strtofloat2(TriSTR) * (r_i_check - r_i_comp);
           Rcorrectionstr:=', transformed r-R='+floattostrF(checkmeanR-check_doc_magR+Rcorrection,ffFixed,0,3)+' (R-I pair)';
         end;
       end
       else
         if r_i_comp=-99 then Icorrectionstr:=', no sequential r & i pairs';

       // Fallback message for V if neither pair was available
       if ((b_v_comp=-99) and (v_r_comp=-99) and (r_i_comp=-99)) then
         Vcorrectionstr:=', no sequential b & v or v & r or r & i pairs';

       // SG-SR block — SG and SR corrections from SG-SR pair
       if ((sg_sr_check<>-99) and (sg_sr_comp<>-99)) then
       begin
         SGcorrection:= strtofloat2(Tg_grSTR_sloan) * strtofloat2(TgrSTR_sloan) * (sg_sr_check - sg_sr_comp);
         SRcorrection:= strtofloat2(Tr_grSTR_sloan) * strtofloat2(TgrSTR_sloan) * (sg_sr_check - sg_sr_comp);
         SGcorrectionstr:=', transformed g-G='+floattostrF(checkmeanSG-check_doc_magSG+SGcorrection,ffFixed,0,3);
         SRcorrectionstr:=', transformed r-R='+floattostrF(checkmeanSR-check_doc_magSR+SRcorrection,ffFixed,0,3)+' (SG-SR pair)';
       end
       else
         if sg_sr_comp=-99 then begin SGcorrectionstr:=', no sequential g & r pairs'; SRcorrectionstr:=SGcorrectionstr; end;

       // SR-SI block — only set SRcorrection if not already set from SG-SR pair
       if ((sr_si_check<>-99) and (sr_si_comp<>-99)) then  // fixed: was >-99
       begin
         SIcorrection:= strtofloat2(Ti_riSTR_sloan) * strtofloat2(TriSTR_sloan) * (sr_si_check - sr_si_comp);
         SIcorrectionstr:=', transformed i-I='+floattostrF(checkmeanSI-check_doc_magSI+SIcorrection,ffFixed,0,3);
         if copy(SRcorrectionstr,3,1)='n' then  // only use SR-SI for SR if SG-SR was not available
         begin
           SRcorrection:= strtofloat2(Tr_riSTR_sloan) * strtofloat2(TriSTR_sloan) * (sr_si_check - sr_si_comp);
           SRcorrectionstr:=', transformed r-R='+floattostrF(checkmeanSR-check_doc_magSR+SRcorrection,ffFixed,0,3)+' (SR-SI pair)';
         end;
       end
       else
         if sr_si_comp=-99 then SIcorrectionstr:=', no sequential r & i pairs';

       // Fallback message for SR if neither Sloan pair was available
       if ((sg_sr_comp=-99) and (sr_si_comp=-99)) then SRcorrectionstr:=', no sequential g & r or r & i pairs';

    end;

  end
  else
  begin
    Bcorrectionstr:='';
    Vcorrectionstr:='';
    Rcorrectionstr:='';
    SGcorrectionstr:='';
    SRcorrectionstr:='';
    SIcorrectionstr:='';
  end;

  message:='';
  if ((count_b>0) and (check_doc_magB>-99)) then
    message:='Check b-B='+floattostrF(checkmeanB-check_doc_magB,ffFixed,0,3)+Bcorrectionstr+', σ='+floattostrF(photometry_stdev[2],ffFixed,0,3)+#10+#13;//report offsets
  if ((count_v>0) and (check_doc_magV>-99)) then
    message:=message+'Check v-V='+floattostrF(checkmeanV-check_doc_magV,ffFixed,0,3)+Vcorrectionstr+', σ='+floattostrF(photometry_stdev[1],ffFixed,0,3)+#10+#13; //report offsets
  if ((count_r>0) and (check_doc_magR>-99)) then
    message:=message+'Check r-R='+floattostrF(checkmeanR-check_doc_magR,ffFixed,0,3)+Rcorrectionstr+', σ='+floattostrF(photometry_stdev[0],ffFixed,0,3)+#10+#13;//report offsets
  if ((count_i>0) and (check_doc_magI>-99)) then
    message:=message+'Check i-I='+floattostrF(checkmeanI-check_doc_magI,ffFixed,0,3)+Icorrectionstr+', σ='+floattostrF(photometry_stdev[28],ffFixed,0,3)+#10+#13;//report offsets
  if ((count_sg>0) and (check_doc_magSG>-99)) then
  message:=message+'Check sg-SG='+floattostrF(checkmeanSG-check_doc_magSG,ffFixed,0,3)+SGcorrectionstr+', σ='+floattostrF(photometry_stdev[23],ffFixed,0,3)+#10+#13;//report offsets
  if ((count_sr>0) and (check_doc_magSR>-99)) then
    message:=message+'Check sr-SR='+floattostrF(checkmeanSR-check_doc_magSR,ffFixed,0,3)+SRcorrectionstr+', σ='+floattostrF(photometry_stdev[22],ffFixed,0,3)+#10+#13;//report offsets
  if ((count_si>0) and (check_doc_magSI>-99)) then
    message:=message+'Check si-SI='+floattostrF(checkmeanSI-check_doc_magSI,ffFixed,0,3)+SIcorrectionstr+', σ='+floattostrF(photometry_stdev[21],ffFixed,0,3)+#10+#13;//report offsets

  if message='' then message:='No valid star(s)/ No comparison magnitude(s) available.  ';
  form_aavso1.sigma_check1.caption:=copy(message,1,length(message)-2);//remove last #13+#10

  for i:=0 to high(color_list) do color_list[i]:=0;//clear icons which have been done
  index:=0;

  with stackmenu1 do
  for c:=0 to high(RowChecked) do {retrieve colour_var1 data from listview}
  begin
    icon_nr:=SubItemImages[c];
    case icon_nr of
              filter_R: filtercolor[c]:=clred;
              filter_V : filtercolor[c]:=clgreen;
              filter_B : filtercolor[c]:=clblue;
              filter_I: filtercolor[c]:=clMaroon; //I FILTER
              filter_SI :filtercolor[c]:=clMaroon+1;//SDSS-i
              filter_SR :filtercolor[c]:=$008CFF {orange};//SDSS-r
              filter_SG :filtercolor[c]:=clgreen+1;//SDSS-g
    end;

    color_used:=false;
    for i:=0 to index do //check if this filter is already in the list
    begin
      if filtercolor[c]=color_list[i] then
      begin
        color_used:=true;
        break;
      end;
    end;
    if color_used=false then
    begin
      color_list[index]:=filtercolor[c];
      index:=index+1;
    end;
  end;

  with form_aavso1.Image_photometry1 do
  begin
    try
    bmp:=TBitmap.Create;
    bmp.PixelFormat:=pf24bit;
    bmp.SetSize(w,h);
    bmp.canvas.brush.color:=clmenu;
    bmp.canvas.rectangle(-1,-1, w+1, h+1);{background}
    bmp.Canvas.Pen.Color := clmenutext;
    bmp.Canvas.Font.Color := clmenutext;
    bmp.Canvas.brush.Style:=bsclear;

    bmp.canvas.moveto(w,h-bspace+5);
    bmp.canvas.lineto(wtext-5,h-bspace+5);{x line}
    bmp.canvas.lineto(wtext-5,bspace);{y line}

    bmp.canvas.font.style:=[fsbold];
    bmp.canvas.textout(5,bspace div 2,'Magn');
    bmp.canvas.textout(w-4*bspace,h-(bspace div 2),date_format{JD (mid) or HJD});
    bmp.canvas.font.style:=[];

    text1:='Var ('+abbrv_var+')';
    textp1:=10+wtext;
    bmp.canvas.textout(textp1,len*3,text1);

    textp2:=textp1+40+bmp.canvas.textwidth(text1);
    text2:='Chk ('+form_aavso1.abrv_check1.text+')';
    bmp.canvas.textout(textp2,len*3,text2);

    textp3:=textp2+40+bmp.canvas.textwidth(text2);
    bmp.canvas.textout(textp3,len*3,'Comp');

    textp4:=textp3+100;

    if head.object_name<>'' then
      bmp.canvas.textout(textp4,len*3,head.object_name)
    else
      bmp.canvas.textout(textp4,len*3,ExtractFilePath(filename2));

    if gaia_based then
      bmp.canvas.textout(textp4,len*8,'Graph values are based on Gaia ensemble')
    else
      bmp.canvas.textout(textp4,len*8,'Graph values are based on COMP star(s)');

    nrmarkX:=trunc(w*5/1000);
    if nrmarkX>0 then
    for c:=0 to nrmarkX do {markers x line}
    begin
      x1:=wtext+round((w-bspace*2)*c/nrmarkX); {x scale has bspace pixels left and right space}
      y1:=h-bspace+5;
      bmp.canvas.moveto(x1,y1);
      bmp.canvas.lineto(x1,y1+5);
      bmp.canvas.textout(x1,y1+5,floattostrf(jd_min+(jd_max-jd_min)*c/nrmarkX,ffFixed,12,5));
    end;

    var_colours:='';//before any exit;
    if magn_min>magn_max then //no data
      exit; //jump to finally and free bmp

    magn_min:=trunc(magn_min*100)/100; {add some rounding}
    magn_max:=trunc(magn_max*100)/100;
    if magn_max-magn_min<0.3 then begin magn_max:=0.15+(magn_max+magn_min)/2; magn_min:=-0.15+(magn_max+magn_min)/2;;end;//minimum range

    range:=magn_max-magn_min;
    if range<-98 then
    begin
      form_aavso1.report_error1.visible:=true;
      exit;
    end
    else
      form_aavso1.report_error1.visible:=false;


    magn_max:=magn_max + range*0.05;  {faint star, bottom}
    magn_min:=magn_min - range*0.05; {bright star, top}

    nrmarkY:=trunc(h*5/400);
    if nrmarkY>0 then
    for c:=0 to nrmarkY do {markers y line}
    begin
      x1:=wtext-5;
      y1:= round(bspace+(h-bspace*2)*c/nrmarkY); {y scale has bspace pixels below and above space}
      bmp.canvas.moveto(x1,y1);
      bmp.canvas.lineto(x1-5,y1);
      bmp.canvas.textout(5,y1,floattostrF(magn_min+(magn_max-magn_min)*c/nrmarkY,ffFixed,5,3));
    end;


    if magn_max>98 then exit;

    scale:=(h-(bspace*2))/(magn_max-magn_min);{pixel per magnitudes}

    //chk
    bmp.Canvas.Pen.Color := clgray;
    bmp.Canvas.brush.color :=clgray;
    plot_square(textp2,len*3,0);
    if jd_max=jd_min then jd_min:=jd_min-1; {prevent run time errors for one image where jd_max-jd_min}
    for c:=0 to high(data[0]) do
    begin
      bmp.Canvas.Pen.Color := filtercolor[c];
      bmp.Canvas.brush.color :=filtercolor[c];
      if ((data[0,c]<>0) and (data[1,c]<>0)) then //valid JD
        plot_square(wtext+round((w-bspace*2)*(data[0,c]-jd_min)/(jd_max-jd_min)), round(bspace+(h-bspace*2)*(data[1,c]-magn_min)/(magn_max-magn_min)   ),round(scale*photometry_stdev[get_filternr(c)]*2.5)); {chk}
    end;

    //comps
    bmp.Canvas.Pen.width:=2;
    bmp.Canvas.Pen.Color := clgray;
    bmp.Canvas.brush.color :=clgray;
    plot_Xsign(textp3,len*3,0);
    for k:=vars_end to high(data) do // plot all comp stars
    for c:=0 to high(data[0]) do
    begin
      if ((data[0,c]<>0) and (data[k,c]<>0)) then //valid JD
      begin
        bmp.Canvas.Pen.Color := filtercolor[c];
        bmp.Canvas.brush.color :=filtercolor[c];
        plot_Xsign(wtext+round((w-bspace*2)*(data[0,c]-jd_min)/(jd_max-jd_min)), round(bspace+(h-bspace*2)*(data[k,c]-magn_min)/(magn_max-magn_min)   ),0); {comp}
        //bmp.canvas.textout(wtext+round((w-bspace*2)*(data[0,c]-jd_min)/(jd_max-jd_min)), round(bspace+(h-bspace*2)*(data[k,c]-magn_min)/(magn_max-magn_min)   ),floattostr(data[k,c])  );
      end;
    end;
    bmp.Canvas.Pen.width:=1;

    //vars
    bmp.Canvas.Pen.Color := clgray;
    bmp.Canvas.brush.color :=clgray;
    plot_point(textp1,len*3,0);

    for k:=2 to vars_end-1 do // plot all var stars
    begin
      jb:=0;
      jv:=0;
      jr:=0;
      ji:=0;
      sg:=0;
      sr:=0;
      si:=0;


      abbrv_var:=clean_abbreviation(ColumnTitles[column_vars[k-2]+1],true); //Caption of this column. Captiona are shifted one

      for fc:=0 to index-1 do //do colour_var1 by colour_var1 too allow linking the graph point and labeling the first
      begin
        counter:=0;
        new_colour:=true;
        average_var_magn:=0;//clear average
        for c:=0 to high(data[0]) do //go trough the rows.
        begin
          if  color_list[fc]=filtercolor[c] then //match with the current colour_var1 processed
          begin
            if ((data[0,c]<>0) and (data[k,c]<>0)) then //valid JD
            begin
              x:=wtext+round((w-bspace*2)*(data[0,c]-jd_min)/(jd_max-jd_min));
              y:=round(bspace+(h-bspace*2)*(data[k,c]-magn_min)/(magn_max-magn_min)   );

              if  new_colour then//new colour_var1 for this column. Mark with abbreviation
              begin
                bmp.canvas.brush.style:=bsClear;
                bmp.canvas.font.size:=8;
                bmp.canvas.textout(x,y, abbrv_var);
              end;

              bmp.Canvas.Pen.Color := filtercolor[c];
              bmp.Canvas.brush.color :=filtercolor[c];
              plot_line_and_point(new_colour,x,y,round(scale*photometry_stdev[get_filternr(c)]*2.5)); {var}
              new_colour:=false;

              average_var_magn:=average_var_magn+data[k,c];//for average magnitude
              inc(counter);
            end;

          end;
        end;//c loop
        if counter<>0 then average_var_magn:= average_var_magn/counter; //average colour for this filter
        if color_list[fc]=clMaroon then ji:=average_var_magn;//infrared
        if color_list[fc]=clred then jr:=average_var_magn;
        if color_list[fc]=clgreen then jv:=average_var_magn;
        if color_list[fc]=clblue then jb:=average_var_magn;
        if color_list[fc]=clgreen+1 then sg:=average_var_magn; //SDSS-g
        if color_list[fc]=$008CFF then sr:=average_var_magn;
        if color_list[fc]=clMaroon+1 then si:=average_var_magn;


      end;//fc loop
      //calculate average colour variable
      if k<=4 then //only calculate for the first three variables the colour due to space problems in menu
      begin
        var_colours:=var_colours+abbrv_var+': ';
        if ((jb<>0) and (jv<>0)) then var_colours:=var_colours+'b-v='+floattostr2(jb-jv)+'  ';
        if ((jv<>0) and (jr<>0)) then var_colours:=var_colours+'v-r='+floattostr2(jv-jr)+'  ';
        if ((jr<>0) and (ji<>0)) then var_colours:=var_colours+'r-i='+floattostr2(jr-ji)+'  ';
        if ((sg<>0) and (sr<>0)) then var_colours:=var_colours+'sg-sr='+floattostr2(sg-sr)+'  ';
        if ((sr<>0) and (si<>0)) then var_colours:=var_colours+'sr-si='+floattostr2(sr-si)+'  ';
        if  k<vars_end-1 then var_colours:=var_colours+#10;//do not add #10 to last line
      end;
    end;//k loop


    finally
      Picture.Bitmap.SetSize(w,h);
      Picture.Bitmap.Canvas.Draw(0,0, bmp);// move bmp to image picture
      bmp.Free;//free it because it is on the heap. Finally is also called if there is an exception or an early exit
      form_aavso1.colour_var1.caption:=var_colours; //display var(s) colour message
    end;
  end;
end;


procedure Tform_aavso1.Image_photometry1MouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  w2,h2 :integer;
begin
  if jd_min=0 then exit;
  w2:=image_photometry1.width;
  h2:=image_photometry1.height;
 // x zero at x=wtext
 // x range is (w-bspace*2)
 jd_mouse:=jd_min+(jd_max-jd_min)*((x*w/w2)-wtext)/(w-bspace*2);//global variable
 form_aavso1.caption:= 'JDmid='+floattostrF(jd_mouse,ffFixed,12,5)+', TimeMid='+prepare_ra6((frac(jd_mouse)+0.5)*2*pi,':')+', Magnitude='+floattostrf(magn_min+(magn_max-magn_min)*(((y*h/h2))-bspace)/(h-bspace*2),ffFixed,5,3);
end;

procedure Tform_aavso1.MenuItem1Click(Sender: TObject);
begin
    Clipboard.Assign(Image_photometry1.Picture.Bitmap);
end;

procedure Tform_aavso1.abrv_check1Change(Sender: TObject);
var
   i         : integer;
begin
  for i:=0 to abrv_comp1.items.count-1 do
  begin
    if form_aavso1.abrv_check1.text=form_aavso1.abrv_comp1.items[i] then
    begin
      form_aavso1.abrv_comp1.checked[i]:=false; // a star can not be both COMP and CHECK at the same time
      break;
    end;
  end;

  abrv_check1.color:=cldefault;
  plot_graph;
end;


function find_mean_measured_magnitude(columnr: integer) : double;//calculate the mean measured magnitude ignoring the filter. Just for sorting the the list in magnitude
var
   count, c         : integer;
   magn, mean_magn  : double;
begin
  count:=0;
  mean_magn:=0;

  for c:=0 to high(RowChecked) do {retrieve data from listview}
  begin
    if RowChecked[c] then
    begin
      magn:=SubItemDouble[c,columnr];
      if magn>0 then
      begin
        mean_magn:=mean_magn+magn;
        inc(count);
      end;
    end;
  end;
  if count>0 then
    result:=mean_magn/count
  else
    result:=-99;//unknown
end;


procedure fill_comp_and_check;
var
  i,count,countV,error2,iau_labeled,theindex  : integer;
  abrv                               : string;
  starinfo, starinfoV                : array of Tstarinfo;
  compstar                           : boolean;
  dummy                              : double;
begin
  with form_aavso1 do
  begin
    abrv_comp1.clear;
    abrv_check1.clear;
    abbrv_variable1.clear;
    color:=cldefault;
    gaia_ensemble1.caption:=('Ensemble '+stackmenu1.reference_database1.text);
    setlength(starinfo,p_nr-p_nr_norm);
    setlength(starinfoV,p_nr-p_nr_norm);
    count:=0;
    countV:=0;

    for i:=p_nr_norm to p_nr-1 do
      if frac((i-p_nr_norm)/3)=0 then //not snr column
      begin
        abrv:=ColumnTitles[i+1];
        theindex:=ColumnTags[i+1];
        compstar:=(copy(abrv,1,2)='00');
        val(copy(abrv,1,5),dummy,iau_labeled);//labeled hhmmss.s+ddmmss because no annotation was found
        if ((compstar=false) or (iau_labeled=0)) then //variables
        begin
          starinfoV[countV].str:=abrv;//store in an array
          starinfoV[countV].x:=find_mean_measured_magnitude(i);
          inc(countV);
        end;
        if ((compstar=true) or (iau_labeled=0)) then //comp stars
        begin
          starinfo[count].str:=abrv;//store in an array
          starinfo[count].x:=find_mean_measured_magnitude(i);
          inc(count);
        end;
      end;

    if countV>0 then //sort variables
    begin
      if sort_alphabetically1.checked=false then
      begin
        QuickSort_records(starinfoV,0,countV-1) ;{ Fast quick sort. Sorts elements in the array A containing records with indices between lo and hi}
      end;
      for i:=0 to countV-1  do  //display in ascending order
        if starinfoV[i].x>0 then
        begin
          abbrv_variable1.items.add(starinfoV[i].str);
        end
        else  //not all images analysed for SD
           abbrv_variable1.items.add(starinfoV[i].str+ ' �Bad!');
    end;

    if count>0 then //sort comparison stars
    begin
      if sort_alphabetically1.checked=false then
      begin
        QuickSort_records(starinfo,0,count-1) ;{ Fast quick sort. Sorts elements in the array A containing records with indices between lo and hi}
        //memo2_message('Variables are sorted on standard deviation in descending order. The standard deviation is added to the variable abbreviation');
      end;
      for i:=0 to count-1  do  //display in ascending order
      begin
        abrv:=starinfo[i].str;
        if starinfo[i].x<=0 then abrv:=abrv+ ' �Bad!';//not saturated and sd found
        if copy(abrv,1,2)='00' then
            abrv_comp1.items.add(abrv);//comp star with known magnitude
        abrv_check1.items.add(abrv);
      end;

    end;
  end;
end;


procedure Tform_aavso1.abbrv_variable1Change(Sender: TObject);
begin
  retrieve_vsp_stars;//Very simple database.
  plot_graph;
end;


procedure Tform_aavso1.FormResize(Sender: TObject);
begin
  plot_graph;
end;

procedure Tform_aavso1.hjd1Change(Sender: TObject);
begin
  plot_graph;
end;


procedure Tform_aavso1.delta_bv2Change(Sender: TObject);
begin
  plot_graph;
end;


procedure Tform_aavso1.abrv_comp1Change(Sender: TObject);
begin
  plot_graph;
end;


procedure Tform_aavso1.abbrv_variable1ClickCheck(Sender: TObject);
var
  ClickedIndex: Integer;
begin
  ClickedIndex:=(Sender as TCheckListBox).ItemIndex;
  if ((clickedindex>=0) and (abbrv_variable1.checked[clickedIndex])) then
    retrieve_vsp_stars;//Very simple database.
  plot_graph;
end;


procedure Tform_aavso1.abbrv_variable1Click(Sender: TObject);
var
  i,count : integer;
begin
  count:=0;
  for i:=0 to abbrv_variable1.items.count-1 do
    if abbrv_variable1.checked[i] then inc(count);
  groupbox_variables1.caption:='Variable(s) x '+inttostr(count);
end;


procedure Tform_aavso1.abbrv_comp1ItemClick(Sender: TObject; Index: integer);
begin
  if copy(form_aavso1.abrv_comp1.items[index],1,11)=copy(form_aavso1.abrv_check1.text,1,11) then  // a star can not be both COMP and CHECK at the same time
    form_aavso1.abrv_check1.text:='';
end;


procedure Tform_aavso1.abrv_comp1Click(Sender: TObject);
var
  i,count : integer;
begin
  count:=0;
  for i:=0 to abrv_comp1.items.count-1 do
    if abrv_comp1.checked[i] then inc(count);
  GroupBox_comp_stars1.caption:='Comparison star(s) x '+inttostr(count);
end;


procedure Tform_aavso1.abrv_comp1ClickCheck(Sender: TObject);
begin
  plot_graph;
end;

//idea to combine red, green and blue in ratio. Doesn't change much.
{procedure Tform_aavso1.Button1Click(Sender: TObject);
var
   c,i,count_r,count_g,count_b,k,blueposition,redposition     : integer;
   dummy,thedate,red,green,blue,Cred, Cblue : double;
   listcheck_g, listcheck_b, listcheck_r : array of double;
begin

  setlength(listcheck_g,high(RowChecked));//list with magnitudes check star
  setlength(listcheck_b,high(RowChecked));//list with magnitudes check star
  setlength(listcheck_r,high(RowChecked));//list with magnitudes check star


  for i:=p_nr_norm to p_nr-1 do
    if (frac((i-p_nr_norm)/3)=0)  then //column with data
    begin
      count_r:=0;
      count_g:=0;
      count_b:=0;


      //find ratios
      for c:=0 to high(RowChecked) do //retrieve data from listview
      begin
        if RowChecked[c] then
        begin
          dummy:=SubItemDouble[c,i];
         // thedate:=
          if dummy>0 then
            begin
              case SubItemImages[c] of 0,24: begin listcheck_r[count_r]:= dummy; inc(count_r);  end;//Red
                                          1: begin listcheck_g[count_g]:= dummy; inc(count_g);  end;//TG or V
                                          2: begin listcheck_b[count_b]:= dummy; inc(count_b);  end;//Blue

              end;//case
            end;
        end;
      end;
      red:=Smedian(listcheck_r,count_r);
      green:=Smedian(listcheck_g,count_g);
      blue:=Smedian(listcheck_b,count_b);

      if IsNaN(green)=false then
      begin
        if IsNaN(blue)=false then Cblue:=green/blue else Cblue:=0;
        if IsNaN(red)=false  then Cred :=green/red else  Cred:=0;




        //Bayer Channel Fusion" (BCF)
        for c:=0 to high(RowChecked) do //retrieve data
        begin
          if ((RowChecked[c]) and (SubItemImages[c]=1)) then //green value
          begin
             green:=SubItemDouble[c,i];
            if green>0 then
            begin
              red:=0;
              blue:=0;
              blueposition:=-1;
              redposition:=-1;
              for k:=0 to high(RowChecked) do //loop in loop
              begin
             // memo2_message(inttostr(i)+'  '+inttostr(c)+' ' +inttostr(k));

                //18  1 259
              //  if ((i>=18) and (c>=1) and (k>=259)) then
              //  beep;


                if ((RowChecked[k]) and (abs(SubItemDouble[c, p_jd_mid]-SubItemDouble[k, p_jd_mid])<SubItemDouble[k, p_exposure]*0.6/(24*3600))) then //checked and same date with 0.6* exposure
                begin
                  if SubItemImages[k]=2 then
                  begin
                    blue:=SubItemDouble[k,i];//add blue
                    blueposition:=k;
                  end;
                  if SubItemImages[k]=24 then
                  begin
                    red:=SubItemDouble[k,i];
                    redposition:=k;
                  end;
                end;

       //         if ((red<>0) and (blue<>0)) then
        //          break;


              end;//for loop
              if ((red<>0) or (blue<>0)) then
              begin
               SubItemDouble[c,i]:=0.5*green+ 0.25*red*Cred+0.25*blue*Cblue;//combine flux of red, green, blue

          //      if ((red=0) or (blue=0)) then
           //              beep;

               if blue<>0 then SubItemDouble[blueposition,i]:=0;
               if red<>0 then SubItemDouble[redposition,i]:=0;



              end;

            end;
          end;
        end;

      end;
    end;
   plot_graph;
end;   }


procedure Tform_aavso1.deselectall1Click(Sender: TObject);
var
   i: integer;
begin
  for i:=0 to abbrv_variable1.items.count-1 do
    abbrv_variable1.checked[i]:=false;
  plot_graph;
end;


procedure Tform_aavso1.deselectcomp1Click(Sender: TObject);
var
   i: integer;
begin
  for i:=0 to abrv_comp1.items.count-1 do
    abrv_comp1.checked[i]:=false;
  plot_graph;
end;


procedure Tform_aavso1.select_in_listview7Click(Sender: TObject);
var
   delta,bestdelta : double;
   row,therow : integer;
begin
  bestdelta:=1E90;
  therow:=0;//safe default
  with stackmenu1.listview7 do
  begin
    for row := 0 to items.Count - 1 do //go through rows
      if Items[row].checked then
      begin
        delta:=abs(jd_mouse - strtofloat2(Items.item[row].subitems.Strings[p_jd_mid]));
        if delta<bestdelta then
        begin
          therow:=row;
          bestdelta:=delta;
        end;
      end;

    Selected := nil; {remove any selection}
    ItemIndex := therow;
    {mark where we are. Important set in object inspector    Listview1.HideSelection := false; Listview1.Rowselect := true}
    Items[therow].MakeVisible(False);{scroll to selected item}
  end;
end;


procedure Tform_aavso1.selectall1Click(Sender: TObject);
var
   i: integer;
begin
  for i:=0 to abbrv_variable1.items.count-1 do
    abbrv_variable1.checked[i]:=true;
  plot_graph;
end;

procedure Tform_aavso1.test_button1Click(Sender: TObject);
var
   i : integer;
begin
  if test_mode=false then
  begin
    for i:=0 to abrv_comp1.count-1 do
      abbrv_variable1.items.Add(abrv_comp1.items[i]);
    test_mode:=true;  //allow this only once.
  end;
end;


procedure Tform_aavso1.gaia_ensemble1Click(Sender: TObject);
begin
  ensemble_database:=gaia_ensemble1.checked;
  abrv_comp1.enabled:=ensemble_database=false;
  sigma_mzero1.enabled:=ensemble_database=false;
  apply_transformation1.enabled:=ensemble_database=false;
  plot_graph;
end;


procedure Tform_aavso1.FormCreate(Sender: TObject);
begin
  {$IFDEF linux}
  abrv_check1.autoDropDown:=false;//then only autocomplete works with more then one character

  {$ELSE}
  abrv_check1.autoDropDown:=true;
  {$ENDIF}
end;


procedure Tform_aavso1.FormClose(Sender: TObject; var CloseAction: TCloseAction );
begin
  get_info; {form_aavso1.release will be done in the routine calling the form}

  closeaction:=caFree; {delete form}
  form_aavso1:=nil;
  mainform1.shape_marker3.visible:=false;
  mainform1.shape_marker4.visible:=false;

  //release memory
  // Column information
  ColumnTitles:=nil;
  ColumnTags:=nil;

  // Row information
  RowChecked:=nil;

  // Subitem information (2D arrays: [row][column])
  SubItemDouble:=nil;  // Converted double values
  SubItemImages:=nil;// Only for the filtered column (1D array per row)

end;


procedure ExtractListViewDataToArrays(ListView: TListView; P_filter: Integer);
var
  i, c: Integer;
begin
  // Extract column information
  SetLength(ColumnTitles, ListView.Columns.Count);
  SetLength(ColumnTags, ListView.Columns.Count);
  for i := 0 to ListView.Columns.Count - 1 do
  begin
    ColumnTitles[i] := ListView.Columns[i].Caption;
    ColumnTags[i] := ListView.Columns[i].Tag;
  end;

  // Extract row data
  SetLength(RowChecked, ListView.Items.Count);
  SetLength(SubItemDouble, ListView.Items.Count);
  SetLength(SubItemImages, ListView.Items.Count); // Only for filtered column

  for c := 0 to ListView.Items.Count - 1 do
  begin
    RowChecked[c] := ListView.Items[c].Checked;

    // Extract subitems
    SetLength(SubItemDouble[c], ListView.Items[c].SubItems.Count);

    for i := 0 to ListView.Items[c].SubItems.Count - 1 do
      SubItemDouble[c,i] := StrToFloatDef(ListView.Items[c].SubItems.Strings[i],-99);

    // Only store image index for the filtered column
     SubItemImages[c] := ListView.Items[c].SubItemImages[P_filter];
  end;
end;


procedure Tform_aavso1.FormShow(Sender: TObject);
begin
  ExtractListViewDataToArrays(stackmenu1.ListView7, P_filter);//copy listview7 data to arrays

  obscode1.text:=obscode;
  gaia_ensemble1.checked:=ensemble_database;
  abrv_comp1.enabled:=ensemble_database=false;

  sigma_mzero1.enabled:=ensemble_database=false;

  sort_alphabetically1.checked:=sort_alphabetically;//For GTK2 do this before filling the combobox otherwise error !!! if true this will trigger a change and set the combobox.sorted
  fill_comp_and_check;//fill comboboxes with stars

  if abbrv_variable1.count>0 then
     retrieve_vsp_stars;//very simple database system  Restore VSP stars

  delimiter1.itemindex:=delim_pos;
  baa_style1.checked:=baa_style;
  hjd1.checked:=hjd_date;
  apply_transformation1.checked:=apply_transformation;

  obstype1.ItemIndex:=obstype;
  aavso_report:='';

  pairsplitter1.position:=report_to_clipboard1.top+report_to_clipboard1.height+8;//set correct for 4k screens with hiDPI settings. Works only in show. Not in create

  if p_nr=p_nr_norm then
  begin
     report_error1.visible:=true;
     exit;
  end;

  test_mode:=false;
  plot_graph;
end;



procedure Tform_aavso1.sort_alphabetically1Change(Sender: TObject);
begin
  abbrv_variable1.sorted:=sort_alphabetically1.checked;//can not do this during dropdown. This gives an error
  abrv_comp1.sorted:=sort_alphabetically1.checked;
  abrv_check1.sorted:=sort_alphabetically1.checked;
end;


procedure Tform_aavso1.suggest_check1Change(Sender: TObject);
begin
  form_aavso1.abbrv_variable1Change(nil);
end;


procedure save_photometry_settings(lpath:string); //save photometry settings for this report
var
    Sett : TmemIniFile;
begin
  try
    Sett := TmemIniFile.Create(lpath);
    sett.clear; {clear any section in the old ini file}
    with mainform1 do
    begin
      sett.writeBool('aavso_report','apply_transformation',apply_transformation);{AAVSO report}
      sett.writeBool('aavso_report','ensemble',ensemble_database);{AAVSO report}

      sett.writeInteger('photometry_tab','measure_mode',stackmenu1.measuring_method1.itemindex);
      sett.writestring('photometry_tab','snr_min_p',stackmenu1.snr_min_photo1.text);
      sett.writestring('photometry_tab','flux_apert',stackmenu1.flux_aperture1.text);
      sett.writestring('photometry_tab','annulus_rad',stackmenu1.annulus_radius1.text);
      sett.writeInteger('photometry_tab','annotate_i',stackmenu1.annotate_mode1.itemindex);
      sett.writeString('photometry_tab','ref_database',stackmenu1.reference_database1.text);
      sett.writestring('photometry_tab','max_period',stackmenu1.max_period1.text);// required?
      sett.WriteBool('photometry_tab','calibration',stackmenu1.photometry_calibrate1.checked);
      sett.WriteBool('photometry_tab','set_saturation', stackmenu1.set_saturation1.checked);//photometry tab
      sett.writestring('photometry_tab','saturation',stackmenu1.saturation_level1.text);
      sett.WriteBool('photometry_tab','disable_autocenter', stackmenu1.disable_autocenter1.checked);//photometry tab
      sett.writestring('photometry_tab',';Format stars: hash|check|star1|star2|star3|star4|star5....;  The hash is the rounded 2*RA/2*DEC in degrees.','');
      sett.writestring('photometry_tab','stars',report_stars_short);

    end;{mainform1}
  finally
    Sett.Free;
  end;
end;


procedure load_photometry_settings(lpath: string);
var
    Sett : TmemIniFile;
    dum  : string;
    c   : integer;
begin
  try
    Sett := TmemIniFile.Create(lpath);
    with mainform1 do
    begin
      apply_transformation:=Sett.ReadBool('aavso_report','apply_transformation',false);//aavso report
      ensemble_database:=Sett.ReadBool('aavso_report','ensemble',false);//aavso report

      c:=Sett.ReadInteger('photometry_tab','measure_mode',1); stackmenu1.measuring_method1.itemindex:=max(c,1);//Do not allow mode one
      dum:=Sett.ReadString('photometry_tab','snr_min_p',''); if dum<>'' then stackmenu1.snr_min_photo1.text:=dum;
      dum:=Sett.ReadString('photometry_tab','flux_apert',''); if dum<>'' then stackmenu1.flux_aperture1.text:=dum;
      dum:=Sett.ReadString('photometry_tab','annulus_rad',''); if dum<>'' then stackmenu1.annulus_radius1.text:=dum;

      c:=Sett.ReadInteger('photometry_tab','annotate_i',2); stackmenu1.annotate_mode1.itemindex:=c;
      dum:=Sett.ReadString('photometry_tab','ref_database',''); if dum<>'' then stackmenu1.reference_database1.text:=dum;
      dum:=Sett.ReadString('photometry_tab','max_period',''); if dum<>'' then stackmenu1.max_period1.text:=dum;
      stackmenu1.photometry_calibrate1.checked:= Sett.ReadBool('photometry_tab','calibration',false);//photometry tab
      stackmenu1.set_saturation1.checked:= Sett.ReadBool('photometry_tab','set_saturation',false);//photometry tab
      dum:=Sett.ReadString('photometry_tab','saturation',''); if dum<>'' then stackmenu1.saturation_level1.text:=dum;
      stackmenu1.disable_autocenter1.checked:= Sett.ReadBool('photometry_tab','disable_autocenter',false);//photometry tab
      report_stars_short:=Sett.ReadString('photometry_tab','stars','');//retrieve stars used
    end; //with mainform1
  finally {also for error it end's here}
    Sett.Free;
  end;

end;


procedure Tform_aavso1.report_to_clipboard1Click(Sender: TObject);
var
    c,date_column,i,icon_nr,m_index : integer;
    err,airmass_str, delim,fnG,detype,baa_extra,magn_type,filter_used,settings,date_format,date_observation,
    abbrv_var_clean,abbrv_check_clean,abbrv_comp_clean,abbrv_comp_clean_report,comp_magn_info,var_magn_str,check_magn_str,comp_magn_str,comments,invalidstr,
    transformation, transform_all_factors,transf_str,varab, aperture_str,upper_filter_used  : string;
    apply_transformation,valid_comp,gaia_ensemble : boolean;
    snr_value,err_by_snr,var_magn,check_magn,var_flux, check_flux,
    var_v_correction,var_b_correction,var_r_correction, var_i_correction,
    var_sg_correction,var_sr_correction,var_si_correction,
    airmass : double;
    PNG: TPortableNetworkGraphic;{FPC}
    vsep : char;
begin
  get_info;//update abbrev_var and others
  gaia_ensemble:=gaia_ensemble1.checked;


  abbrev_check:=abrv_check1.text;
  if ((length(abbrev_check)<1) or (column_check<0)) then
  begin
    abrv_check1.color:=clred;
    exit;
  end
  else
    abrv_check1.color:=cldefault;

  abbrv_check_clean:=clean_abbreviation(abbrev_check,false); //no underscores in COMP stars.

  variable_clean:='';
  if length(column_vars)>0 then
  begin
    abbrv_variable1.color:=cldefault;
    for i:=0 to high(column_vars) do
    begin
      varab:= ColumnTitles[column_vars[i]+1];//variable_clean with still underscore. Note the captions are one position shifted.
      if copy(varab,1,1)<>'0' then //Do not store comp stars added bij test button. After restore they would end up in comp star combobox.
        variable_clean:= variable_clean+clean_abbreviation(varab,false)+'|'
    end;
  end
  else
  begin
    abbrv_variable1.color:=clred;
    exit;
  end;


  abbrv_comp_clean:='';
  if length(column_comps)>0 then  //add comp stars
  begin
    abrv_comp1.color:=cldefault;
    for i:=0 to high(column_comps) do
      abbrv_comp_clean:= abbrv_comp_clean+clean_abbreviation(ColumnTitles[column_comps[i]+1],false)+'|'; //variable_clean with still underscore. Note the captions are one position shifted.
  end
  else
  if gaia_ensemble=false then
  begin
    abrv_comp1.color:=clred;
    exit;
  end
  else
    abrv_comp1.color:=cldefault;


  delete(abbrv_comp_clean,length(abbrv_comp_clean),1);//remove last "|"
  store_vsp_stars( abbrv_check_clean+'|'+variable_clean+abbrv_comp_clean); //simple database in settings key report_stars


  apply_transformation:=apply_transformation1.checked;
//  stdev_valid:=(photometry_stdev[SubItemImages[c]]>0.0001);
  if delimiter1.text=',' then vsep:=';' else vsep:=',';//valid seperator


  delim:=delimiter1.text;
  if delim='tab' then delim:=#9;

  if baa_style1.checked then
  begin
    detype:='AAVSO EXT BAA V1.00';
    baa_extra:='#LOCATION='+sitelat+' '+sitelong+' '+siteelev+LineEnding+
               '#TELESCOPE='+TELESCOP+LineEnding+
               '#CAMERA='+instrum+LineEnding;
  end
  else
  begin
    detype:='Extended';
    baa_extra:='';
  end;
  if hjd1.Checked then
  begin
    date_format:='HJD';
    date_column:=P_jd_helio;
  end
  else
  begin
    date_format:='JD';
    date_column:=P_jd_mid;
  end;


  if gaia_ensemble then
  begin
    settings:=stackmenu1.reference_database1.text+vsep;
    comments:='CMAG ensemble using transformed Gaia magnitudes.'
  end
  else
  begin
    settings:=''; //not relevant
    comments:='';
  end;

  aperture_str:=stackmenu1.flux_aperture1.text;
  if pos('px',aperture_str)=0 then aperture_str:=aperture_str+' HFD';
  settings:=settings+' Aperture='+aperture_str+vsep+' annulus='+stackmenu1.annulus_radius1.text;
//  if (disable_autocenter1.checked and disable_autocenter1.enabled) then settings:=settings+' Disabled autcenter';


  if apply_transformation then
  begin
    transform_all_factors:=
    '#Only the variable is transformed'+LineEnding+
    '#Johnson Cousins: Transf corr B = Tb_bv * Tbv *((b-v)var - (b-v)comp),   Transf corr V = Tv_bv * Tbv *((b-v)var - (b-v)comp),   Transf corr V = Tv_vr * Tvr *((v-r)var - (v-r)comp)'+LineEnding+
    '#Johnson Cousins: Transf corr R = Tr_vr * Tvr *((v-r)var - (v-r)comp),   Transf corr R = Tr_ri * Tri *((r-i)var - (r-i)comp),   Transf corr I = Ti_ri * Tri *((r-i)var - (r-i)comp)'+LineEnding+
    '#Tbv= ' + TbvSTR+LineEnding+
    '#Tb_bv= ' + Tb_bvSTR+LineEnding+
    '#Tv_bv= ' + Tv_bvSTR+LineEnding+
    '#Tvr= ' + TvrSTR+LineEnding+
    '#Tv_vr= ' + Tv_vrSTR+LineEnding+
    '#Tr_vr= ' + Tr_vrSTR+LineEnding+
    '#Tri= ' + TriSTR+LineEnding+
    '#Tr_ri= ' + Tr_riSTR+LineEnding+
    '#Ti_ri= ' + Ti_riSTR+LineEnding;


    if TgrSTR_sloan<>'1' then
    transform_all_factors:=transform_all_factors+
    '#Sloan: Transf corr SG = Tg_gr * Tgr *((sg-sr)var - (sg-sr)comp),   Transf corr SR = Tr_gr * Tgr *((sg-sr)var - (sg-sr)comp),   Transf corr SR = Tr_ri_sloan * Tri_sloan *((sr-si)var - (sr-si)comp),   Transf corr SI = Ti_ri_sloan * Tri_sloan *((sr-si)var - (sr-si)comp)'+LineEnding+
    '#Tgr= ' + TgrSTR_sloan+LineEnding+
    '#Tg_gr= ' + Tg_grSTR_sloan+LineEnding+
    '#Tr_gr= ' + Tr_grSTR_sloan+LineEnding+
    '#Tri= ' + TriSTR_sloan+LineEnding+
    '#Tr_ri= ' + Tr_riSTR_sloan+LineEnding+
    '#Ti_ri= ' + Ti_riSTR_sloan+LineEnding;


  end
  else
    transform_all_factors:='';

  if stackmenu1.annotate_mode1.itemindex<5 then //local database
    chartID:='na'; //else it comes from VSP download

  aavso_report:= '#TYPE='+detype+LineEnding+
                 '#OBSCODE='+obscode+LineEnding+
                 '#SOFTWARE=ASTAP, v'+astap_version+LineEnding+
                 '#DELIM='+delimiter1.text+LineEnding+
                 '#DATE='+date_format+LineEnding+
                 '#OBSTYPE='+obstype1.text+LineEnding+
                 '#COMMENTS='+comments+LineEnding+
                  baa_extra+
                  transform_all_factors+
                 '#'+LineEnding+
                 '#NAME'+delim+'DATE'+delim+'MAG'+delim+'MERR'+delim+'FILT'+delim+'TRANS'+delim+'MTYPE'+delim+'CNAME'+delim+'CMAG'+delim+'KNAME'+delim+'KMAG'+delim+'AIRMASS'+delim+'GROUP'+delim+'CHART'+delim+'NOTES'+LineEnding;




   for m_index:=0 to high(column_vars) do //do all variables. This is not an efficient loop since the comp stars are read every time but was easy to code.
   begin
     if gaia_ensemble=false then
       calc_star_colour(column_vars[m_index]);//calculate the b-v of the variable
     for c:=0 to high(RowChecked) do
     begin
       if RowChecked[c] then
       begin
         snr_value:=SubItemDouble[c,column_vars[m_index]+1 {P_snr}];
         if snr_value>0 then
         begin
           err_by_snr:=2 {1.087}/snr_value;

           if  (photometry_stdev[SubItemImages[c]]>0.0001)=false then
             str(err_by_snr:1:4,err){SNR method.Note SNR is in ADU but for snr above 20 error is small. For e-/adu<1 error becomes larger. Factor 2 is a practical factor}
           else
             str(math.max(err_by_snr, photometry_stdev[get_filternr(c)]):1:4,err);{standard deviation of Check  star. Use math.min in case the different passbands are used and magnitude chekc stars swings heavilly}

           airmass:=SubItemDouble[c,P_airmass];
           if airmass>0 then  str(airmass:0:3,airmass_str) else airmass_str:='na' ;

           filter_used:=stackmenu1.listview7.Items.item[c].subitems.Strings[P_filter]; //take from header

           comp_magn_info:='';//clear summation of messages;
           var_magn_str:='?';//clear for case failure
           comp_magn_str:='?';//clear for case failure
           check_magn_str:='?';//clear for case failure

           if pos('On',stackmenu1.reference_database1.text)=0 then //local database
             if uppercase(copy(stackmenu1.reference_database1.text,1,1))='P' then magn_type:='transformed' else {DR4 transformation 2026-12}
             if pos('v',name_database)>0 then magn_type:='Local V.'{P database 2026-12} else magn_type:='using BM magnitude.'
           else  //online database
             magn_type:='transformed';

           if gaia_ensemble=false then //Mode magnitude relative to comp star
           begin
             if length(column_comps)=0 then exit;//no comp info

             comp_magn_info:=comp_magn_info+comps_info[c].warning;
             valid_comp:=comps_info[c].valid;
             if valid_comp then //valid comp star(s)
             begin
               var_flux:=SubItemDouble[c,column_vars[m_index]+2];

               if var_flux>0 then //valid conversion string to float
                 var_magn:= 21- ln(comps_info[c].ratio*var_flux)*2.5/ln(10)
               else
                 var_magn:=99;

               transformation:='';
               icon_nr:=SubItemImages[c];

               if ((apply_transformation) and (gaia_ensemble=false) and (icon_nr in [1,2,24,28,21,22,23] )) then //currently transformation only possible with B, V, R, I, SG,SR,SI filter
               begin
                 //transformation
                 // Tv_bv * Tbv* ((b-v)tgt – (B-V)comp)
                 transf_str:='YES';

                 if icon_nr=filter_B then //B correction
                 begin
                   if color_info[c].b_v_var<>-99 then
                   begin
                   var_b_correction:= strtofloat2(Tb_bvSTR) * strtofloat2(TbvSTR) * (color_info[c].b_v_var - color_info[c].b_v_comp);
                   var_magn:=var_magn+var_b_correction;
                   transformation:='Transf corr. '+floattostr3(var_b_correction)+'='+Tb_bvSTR+'*'+TbvSTR+'*('+floattostr3(color_info[c].b_v_var)+'-'+floattostr3(color_info[c].b_v_comp)+'). Filter used '+filter_used+'. ';
                   filter_used:='B';//change TB to B
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve b-v. Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end
                 else
                 if icon_nr=filter_V then //V correction
                 begin
                   if color_info[c].b_v_var<>-99 then  // prefer B-V pair
                   begin
                     var_v_correction:= strtofloat2(Tv_bvSTR) * strtofloat2(TbvSTR) *
                                        (color_info[c].b_v_var - color_info[c].b_v_comp);
                     var_magn:=var_magn+var_v_correction;
                     transformation:='Transf corr. '+floattostr3(var_v_correction)+'='+
                                     Tv_bvSTR+'*'+TbvSTR+'*('+
                                     floattostr3(color_info[c].b_v_var)+'-'+
                                     floattostr3(color_info[c].b_v_comp)+'). Filter used '+filter_used+'.';
                     filter_used:='V';
                   end
                   else
                   if color_info[c].v_r_var<>-99 then  // fallback to V-R pair
                   begin
                     var_v_correction:= strtofloat2(Tv_vrSTR) * strtofloat2(TvrSTR) *
                                        (color_info[c].v_r_var - color_info[c].v_r_comp);
                     var_magn:=var_magn+var_v_correction;
                     transformation:='Transf corr. '+floattostr3(var_v_correction)+'='+
                                     Tv_vrSTR+'*'+TvrSTR+'*('+
                                     floattostr3(color_info[c].v_r_var)+'-'+
                                     floattostr3(color_info[c].v_r_comp)+'). Filter used '+filter_used+' (V-R pair).';
                     filter_used:='V';
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve b-v or v-r. '+
                                     'Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end
                 else
                 if icon_nr=filter_R then //R correction
                 begin
                   if color_info[c].v_r_var<>-99 then  // prefer V-R pair
                   begin
                     var_r_correction:= strtofloat2(Tr_vrSTR) * strtofloat2(TvrSTR) *
                                        (color_info[c].v_r_var - color_info[c].v_r_comp);
                     var_magn:=var_magn+var_r_correction;
                     transformation:='Transf corr. '+floattostr3(var_r_correction)+'='+
                                     Tr_vrSTR+'*'+TvrSTR+'*('+
                                     floattostr3(color_info[c].v_r_var)+'-'+
                                     floattostr3(color_info[c].v_r_comp)+'). Filter used '+filter_used+'.';
                     filter_used:='R';
                   end
                   else
                   if color_info[c].r_i_var<>-99 then  // fallback to R-I pair
                   begin
                     var_r_correction:= strtofloat2(Tr_riSTR) * strtofloat2(TriSTR) *
                                        (color_info[c].r_i_var - color_info[c].r_i_comp);
                     var_magn:=var_magn+var_r_correction;
                     transformation:='Transf corr. '+floattostr3(var_r_correction)+'='+
                                     Tr_riSTR+'*'+TriSTR+'*('+
                                     floattostr3(color_info[c].r_i_var)+'-'+
                                     floattostr3(color_info[c].r_i_comp)+'). Filter used '+filter_used+' (R-I pair).';
                     filter_used:='R';
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve v-r or r-i. '+
                                     'Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end
                 else
                 if icon_nr=filter_I then//I correction
                 begin
                   if color_info[c].r_i_var<>-99 then
                   begin
                     var_i_correction:= strtofloat2(Ti_riSTR) * strtofloat2(TriSTR) * (color_info[c].r_i_var{var} - color_info[c].r_i_comp); // Transf corr i = Ti_ri * Tri *((r-i) - (R-I))
                     var_magn:=var_magn + var_i_correction;
                     transformation:='Transf corr. '+floattostr3(var_i_correction)+'='+Ti_riSTR+'*'+TriSTR+'*('+floattostr3(color_info[c].r_i_var)+'-'+floattostr3(color_info[c].r_i_comp)+'). Filter used '+filter_used+'.';
                     filter_used:='I';//change Ic to I
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve r-i. Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                  end;
                 end
                 else
                 if icon_nr=filter_SG then//SG correction
                 begin
                   if color_info[c].sg_sr_var<>-99 then
                   begin
                     var_sg_correction:= strtofloat2(Tg_grSTR_sloan) * strtofloat2(TgrSTR_sloan) * (color_info[c].sg_sr_var{var} - color_info[c].sg_sr_comp); // Transf corr SR = Tr_vr_sloan * Tvr_sloan *((sv-sr) - (SV-SR))
                     var_magn:=var_magn + var_sg_correction;
                     transformation:='Transf corr. '+floattostr3(var_sg_correction)+'='+Tg_grSTR_sloan+'*'+TgrSTR_sloan+'*('+floattostr3(color_info[c].sg_sr_var)+'-'+floattostr3(color_info[c].sg_sr_comp)+'). Filter used '+filter_used+'.';
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve g-r. Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end

                 else
                 if icon_nr=filter_SR then //SR correction
                 begin
                   if color_info[c].sg_sr_var<>-99 then  // prefer SG-SR pair
                   begin
                     var_sr_correction:= strtofloat2(Tr_grSTR_sloan) * strtofloat2(TgrSTR_sloan) *
                                         (color_info[c].sg_sr_var - color_info[c].sg_sr_comp);
                     var_magn:=var_magn+var_sr_correction;
                     transformation:='Transf corr. '+floattostr3(var_sr_correction)+'='+
                                     Tr_grSTR_sloan+'*'+TgrSTR_sloan+'*('+
                                     floattostr3(color_info[c].sg_sr_var)+'-'+
                                     floattostr3(color_info[c].sg_sr_comp)+'). Filter used '+filter_used+'.';
                   end
                   else
                   if color_info[c].sr_si_var<>-99 then  // fallback to SR-SI pair
                   begin
                     var_sr_correction:= strtofloat2(Tr_riSTR_sloan) * strtofloat2(TriSTR_sloan) *
                                         (color_info[c].sr_si_var - color_info[c].sr_si_comp);
                     var_magn:=var_magn+var_sr_correction;
                     transformation:='Transf corr. '+floattostr3(var_sr_correction)+'='+
                                     Tr_riSTR_sloan+'*'+TriSTR_sloan+'*('+
                                     floattostr3(color_info[c].sr_si_var)+'-'+
                                     floattostr3(color_info[c].sr_si_comp)+'). Filter used '+filter_used+' (SR-SI pair).';
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve sg-sr or sr-si. '+
                                     'Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end
                 else
                 if icon_nr=filter_SI then//SI correction
                 begin
                   if color_info[c].r_i_var<>-99 then
                     begin
                     var_si_correction:= strtofloat2(Ti_riSTR_sloan) * strtofloat2(TriSTR_sloan) * (color_info[c].r_i_var{var} - color_info[c].r_i_comp);
                     var_magn:=var_magn + var_si_correction;
                     transformation:='Transf corr. '+floattostr3(var_si_correction)+'='+Ti_riSTR_sloan+'*'+TriSTR_sloan+'*('+floattostr3(color_info[c].r_i_var)+'-'+floattostr3(color_info[c].r_i_comp)+'). Filter used '+filter_used+'.';
                   end
                   else
                   begin
                     transformation:='Transformation failed. Could not retrieve r-i. Comp too faint or not imaged in two colours ?';
                     transf_str:='NO';
                   end;
                 end;
               end
               else
               begin
                 transf_str:='NO'; //No is no transformation, YES is transformation.
                 upper_filter_used:=uppercase(filter_used);
                 if upper_filter_used='BLUE' then filter_used:='TB' else
                 if upper_filter_used='GREEN' then filter_used:='TG' else
                 if upper_filter_used='RED' then filter_used:='TR' else
               end;

               str(var_magn:0:3,var_magn_str);

               check_flux:=SubItemDouble[c,column_check+2];

               if check_flux>0 then //valid conversion string to float
               begin
                 check_magn:=21- ln(comps_info[c].ratio*check_flux)*2.5/ln(10);
                 str(check_magn:0:3,check_magn_str);
               end
               else
               begin
                 check_magn:=-99; //this will put a # in front if the report line.
                 check_magn_str:='invalid';
               end;

               if length(column_comps)>1 then //ensemble, else single comp star
               begin
                 comp_magn_info:=comp_magn_info+'Ensemble: '+ abbrv_comp_clean;
                 abbrv_comp_clean_report:='ENSEMBLE';
                 comp_magn_str:='na';
               end
               else
               begin
                 abbrv_comp_clean_report:=clean_abbreviation(ColumnTitles[column_comps[i]+1],true);//single comp star
                 comp_magn_str:=floattostr3(comps_info[c].documented_comp_magn);//from process_comp_stars
               end;

             end //valid comp_str
             else
             begin
               var_magn:=-99;
               check_magn:=-99;
             end;

           end //no ensemble mode
           else
           begin
             var_magn:=SubItemDouble[c,column_vars[m_index]];
             str(var_magn:0:3,var_magn_str);
             check_magn:=SubItemDouble[c,column_check];
             str(check_magn:0:3,check_magn_str);

             valid_comp:=true; //ensemble mode, no conversion error because comp is not used
             abbrv_comp_clean_report:='ENSEMBLE';
             comp_magn_str:='na';
             if uppercase(copy(stackmenu1.reference_database1.text,1,1))='P' then {DR4 transformation 2026-12}
               comp_magn_info:='Ensemble of Gaia DR4 stars ('+ magn_type+')'
             else
             if pos('On',stackmenu1.reference_database1.text)>0 then {ESA archive 2026-12}
               comp_magn_info:='Ensemble of Gaia DR'+inttostr(online_gaia_release)+' stars ('+ magn_type+')'
             else
               comp_magn_info:='Ensemble of Gaia DR3 stars ('+ magn_type+')';
             transf_str:='NO'; //No is no transformation, YES is transformation.
           end;


           if ((valid_comp=false) or(var_magn<0) or (check_magn<0)) then invalidstr:='# ' else invalidstr:='';

           abbrv_var_clean:=clean_abbreviation(stackmenu1.listview7.Column[column_vars[m_index]+1].Caption,true); //Note the captions are one position shifted.

           if gaia_ensemble then //else comparison stars are used.
             if stackmenu1.ListView7.Items.item[c].SubitemImages[P_calibration]<>SubItemImages[c] then
                comp_magn_info:=comp_magn_info+'  WARNING INCOMPATIBLE FILTER AND DATABASE PASSBAND! VALID FILTERS CV/U/V/TG/G/TB/B/R/TR/SI/SR/SG.';

           if stackmenu1.disable_autocenter1.checked then comp_magn_info:=comp_magn_info+' Autocenter disabled. ';//warning

           aavso_report:= aavso_report+ invalidstr+ abbrv_var_clean + delim +
                          StringReplace(stackmenu1.listview7.Items.item[c].subitems.Strings[date_column],',','.',[])+delim+
                          var_magn_str+delim+
                          err+
                          delim+filter_used+delim+
                          transf_str+delim+{'NO'or'YES'}
                          'STD'+delim+
                          abbrv_comp_clean_report+delim+
                          comp_magn_str+delim+
                          abbrv_check_clean+delim+
                          check_magn_str+delim+
                          airmass_str+delim+
                          'na'+delim+ {group}
                          chartID +delim+
                          transformation+comp_magn_info+settings+LineEnding;


           date_observation:=copy(stackmenu1.listview7.Items.item[c].subitems.Strings[P_date],1,10);
         end;// valid snr loop
       end;//if RowChecked[c] then
     end;//for c:=0 to high(RowChecked) do
   end;// for m_index:=0 to

  to_clipboard:=(sender=report_to_clipboard1); {report to clipboard of file}

  memo1.lines.text:=aavso_report;
  memo1.SelStart:=Length(aavso_report);
  memo1.SelLength:=0;
  application.processmessages;

  if to_clipboard then
    Clipboard.AsText:=LineEnding+aavso_report
  else
  begin
    savedialog1.filename:=stringreplace(clean_abbreviation(ColumnTitles[column_vars[0]+1],false),'?','',[rfReplaceAll])+'_'+date_observation+'_report.txt';
//    savedialog1.filename:=stringreplace(clean_abbreviation(stackmenu1.listview7.Column[column_vars[m_index]+1].Caption,false),'?','',[rfReplaceAll]) +'_'+date_observation+'_report.txt';
    savedialog1.initialdir:=ExtractFilePath(filename2);
    if sender=nil then
       savedialog1.filename:=savedialog1.initialdir+savedialog1.filename; //add path
    savedialog1.Filter := '(*.txt)|*.txt';
    if ((sender=nil) or (savedialog1.execute)) then
    begin
      log_to_file2(savedialog1.filename, aavso_report);
      png:= TPortableNetworkGraphic.Create;   {FPC}
      try
        PNG.Assign(Image_photometry1.Picture.Graphic);    //Convert data into png
        fnG:=ChangeFileExt(savedialog1.filename,'_graph.png');
        PNG.SaveToFile(fnG);
        finally
         PNG.Free;
      end;
      memo2_message('AAVSO report written to: '+savedialog1.filename + '   and   '+fnG);
    end
    else
    exit;
  end;
  save_settings2; {save configuration}
//  save_settings(ChangeFileExt(savedialog1.filename,' Add this file to the tab photometry files to reuse the settings.cfg')); //put a copy in the image folder
  save_photometry_settings(ChangeFileExt(savedialog1.filename,' Add this file to the tab photometry files to reuse the settings.ini')); //save photometry settings for this report
end;


end.


param([string]$source,[string]$target,[int]$width,[int]$high,[string]$sound)
$ErrorActionPreference="Stop"
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class HB {
const string dll=@"C:\Program Files\HandBrake\hb.dll";
[DllImport(dll)] public static extern int hb_global_init_no_hardware();
[DllImport(dll)] public static extern IntPtr hb_init(int v);
[DllImport(dll)] public static extern int hb_add_json(IntPtr h,[MarshalAs(UnmanagedType.LPUTF8Str)]string s);
[DllImport(dll)] public static extern void hb_start(IntPtr h);
[DllImport(dll)] public static extern IntPtr hb_get_state_json(IntPtr h);
[DllImport(dll)] public static extern IntPtr hb_filter_get_short_name(int i);
}
"@
[void][HB]::hb_global_init_no_hardware()
$h=[HB]::hb_init(1)
function Encode-Video($src,$dest,$w,$height,$audio){
$j=@{SequenceID=1;Source=@{Path=$src;Title=1;Angle=1};Destination=@{File=$dest;ChapterMarkers=$false;Mux='av_mp4';AlignAVStart=$true};Video=@{Encoder='x265_10bit';MultiPass=$false;Turbo=$false;Quality=21.0;Preset='medium'};Audio=@{AudioList=@($audio)};Filters=@{FilterList=@(@{ID=12;Settings=@{mode=0}},@{ID=23;Settings=@{'crop-top'=0;'crop-bottom'=0;'crop-left'=0;'crop-right'=0;width=$w;height=$height}})};PAR=@{Num=1;Den=1}}
[HB]::hb_add_json($h,($j|ConvertTo-Json -Depth 10 -Compress))
[HB]::hb_start($h)
do {
Start-Sleep -Seconds 1
$s=[Runtime.InteropServices.Marshal]::PtrToStringAnsi([HB]::hb_get_state_json($h))|ConvertFrom-Json
}until($s.State -in 'WORKDONE','IDLE')
$s|ConvertTo-Json
if($s.State -ne 'WORKDONE' -or $s.WorkDone.Error -ne 0){throw 'Error de HandBrake'}
}
if($sound -eq "aac"){Encode-Video $source $target $width $high @{Track=0;Encoder="copy:aac"}}else{Encode-Video $source $target $width $high @()}

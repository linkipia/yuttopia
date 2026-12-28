extends RefCounted
## Modern civil time for the stops in Region.NAMES. No network or device zone needed.
const Region=preload("res://game/regions.gd")
const STANDARD_HOURS=[
	[9,9,9,9,9,9,9,9],           # Korea
	[-8,-8,-8,-6,-5,-8,-5,-5],   # Pacific, Chicago and Eastern
	[9,9,9,9,9,9,9,9],           # Japan
	[8,8,8,8,8,8,8,8],           # China
	[1,1,1,1,1,1,1,1],           # France
	[0,0,0,0,0,0,0,0],           # UK
	[1,1,1,1,1,1,1,1],           # Germany
	[-3,-3,-3,-4,-3,-3,-3,-3],   # Brazil, Manaus on Amazon time
	[8,7,8,7,7,7,7,7],           # Bali and Lombok, the remaining stops on Java
	[-6,-6,-6,-6,-6,-5,-6,-6],   # Mexico, Cancún on Eastern Standard Time
	[7,7,7,7,7,7,7,7],           # Thailand
	[8,8,8,8,8,8,8,8]]           # Philippines

# The Sunday on or before a given day, at an hour expressed in UTC.
static func sunday(year:int,month:int,day:int,hour:int)->int:
	var stamp=Time.get_unix_time_from_datetime_dict({"year":year,"month":month,"day":day,"hour":hour})
	return stamp-Time.get_date_dict_from_unix_time(stamp).weekday*86400

static func offset(city:int,utc:int)->int:
	var country=city/Region.PER
	var hours=STANDARD_HOURS[country][city%Region.PER]
	if country==1:
		# US clocks change at 02:00 local time, standard in March and daylight in November.
		var year=Time.get_date_dict_from_unix_time(utc).year
		if utc>=sunday(year,3,14,2-hours) and utc<sunday(year,11,7,1-hours):hours+=1
	elif country in [4,5,6]:
		# All European stops switch at 01:00 UTC on the last Sundays of March and October.
		var year=Time.get_date_dict_from_unix_time(utc).year
		if utc>=sunday(year,3,31,1) and utc<sunday(year,10,31,1):hours+=1
	return hours

static func local_time(city:int,utc:int)->Dictionary:
	return Time.get_time_dict_from_unix_time(utc+offset(city,utc)*3600)


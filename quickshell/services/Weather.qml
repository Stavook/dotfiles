pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property bool ready: false
    property string city: ""
    property real lat: 0
    property real lon: 0
    property int temp: 0
    property int feels: 0
    property int high: 0
    property int low: 0
    property int humidity: 0
    property int wind: 0
    property string windDir: ""
    property int rain: 0
    property string sunrise: ""
    property string sunset: ""
    property string desc: ""
    property string icon: ""

    function get(url, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status === 200) {
                try { done(JSON.parse(xhr.responseText)); } catch (e) {}
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function compass(deg) {
        return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Math.round(deg / 45) % 8];
    }

    function describe(code, day) {
        if (code === 0) return [day ? "" : "", "Clear"];
        if (code === 1 || code === 2) return [day ? "" : "", "Partly cloudy"];
        if (code === 3) return ["", "Overcast"];
        if (code === 45 || code === 48) return ["", "Fog"];
        if ([65, 67, 82].includes(code)) return ["", "Heavy rain"];
        if ([51, 53, 55, 56, 57, 61, 63, 66, 80, 81].includes(code)) return ["", "Rain"];
        if ([71, 73, 75, 77, 85, 86].includes(code)) return ["", "Snow"];
        if ([95, 96, 99].includes(code)) return ["", "Thunderstorm"];
        return ["", "Cloudy"];
    }

    function refresh() {
        if (city === "") {
            get("http://ip-api.com/json/?fields=status,city,lat,lon", loc => {
                if (loc.status !== "success") return;
                root.city = loc.city; root.lat = loc.lat; root.lon = loc.lon;
                refresh();
            });
            return;
        }
        get(`https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}`
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,wind_direction_10m,weather_code,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&timezone=auto&forecast_days=1", w => {
            const c = w.current, d = w.daily;
            const [i, text] = describe(c.weather_code, c.is_day);
            root.icon = i; root.desc = text;
            root.temp = Math.round(c.temperature_2m);
            root.feels = Math.round(c.apparent_temperature);
            root.high = Math.round(d.temperature_2m_max[0]);
            root.low = Math.round(d.temperature_2m_min[0]);
            root.humidity = c.relative_humidity_2m;
            root.wind = Math.round(c.wind_speed_10m);
            root.windDir = compass(c.wind_direction_10m);
            root.rain = d.precipitation_probability_max[0] ?? 0;
            root.sunrise = (d.sunrise[0] ?? "").slice(11, 16);
            root.sunset = (d.sunset[0] ?? "").slice(11, 16);
            root.ready = true;
        });
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}

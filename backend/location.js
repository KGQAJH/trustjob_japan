const express = require("express");
const axios = require("axios");
const router = express.Router();

router.post("/location", async (req, res) => {
  const { latitude, longitude } = req.body;

  try {
    const response = await axios.get(
      `https://maps.googleapis.com/maps/api/geocode/json?latlng=${latitude},${longitude}&key=AIzaSyAeDhAEgf7JkEBaCAGQPfhMkECG1X8RGZg`
    );

    const addressComponents = response.data.results[0].address_components;
    const district = addressComponents.find((component) =>
      component.types.includes("administrative_area_level_2")
    )?.long_name;

    if (district) {
      res.json({ location: district });
    } else {
      res.status(404).json({ message: "위치 정보를 찾을 수 없습니다." });
    }
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "위치 정보를 가져오는 중 오류 발생" });
  }
});

module.exports = router;
